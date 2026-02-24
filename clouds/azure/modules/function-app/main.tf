########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure Functions pricing has two models: Consumption (pay-per-use) and
# Premium/Dedicated (always-on instances).
#
# Consumption Plan (Y1) -- equivalent to AWS Lambda:
#   Requests: $0.20 per 1M executions (first 1M/mo free)
#   Duration: $0.000016/GB-s (first 400K GB-s/mo free)
#
#   | Executions/mo | Memory | Avg Duration | Requests | Duration | Total   |
#   |---------------|--------|-------------|----------|----------|---------|
#   | 100K          | 128 MB | 100ms       | $0       | $0       | ~$0*    |
#   | 1M            | 128 MB | 200ms       | $0.20    | $1.80    | ~$2     |
#   | 1M            | 512 MB | 200ms       | $0.20    | $7.20    | ~$7     |
#   | 10M           | 256 MB | 100ms       | $2.00    | $18.00   | ~$20    |
#   | 100M          | 128 MB | 50ms        | $20.00   | $9.00    | ~$29    |
#
#   *Free tier covers first 1M requests + 400K GB-seconds/mo.
#
# Elastic Premium Plans (pre-warmed instances, VNet support):
#   EP1 (1 vCPU, 3.5 GB RAM):  ~$146/mo per instance
#   EP2 (2 vCPU, 7 GB RAM):    ~$292/mo per instance
#   EP3 (4 vCPU, 14 GB RAM):   ~$584/mo per instance
#   Note: EP plans auto-scale; you pay for minimum 1 always-warm instance.
#
# Application Insights:
#   Ingestion: ~$2.76/GB (first 5 GB/mo free)
#   Dev:  ~$0-5/mo (low telemetry volume)
#   Prod: ~$10-50/mo depending on request volume
#
# Storage Account (required for function code and state):
#   Hot tier: ~$0.018/GB/mo
#   Transactions: ~$0.004/10K operations
#   Typical function app: ~$0.50-2/mo (minimal storage)
#
# Total estimates:
#   Dev (Consumption, App Insights):         ~$0-5/mo
#   Staging (Consumption, App Insights):     ~$5-20/mo
#   Prod (EP1, App Insights, VNet):          ~$150-200/mo
#   Prod high-volume (EP2, App Insights):    ~$300-350/mo
#

locals {
  full_name = "${var.name_prefix}-${var.function_name}"

  # Storage account names must be globally unique, 3-24 chars, lowercase alphanumeric only.
  # Generate a deterministic name from the prefix if not explicitly provided.
  storage_account_name = var.storage_account_name != null ? var.storage_account_name : substr(
    replace("${var.name_prefix}${var.function_name}sa", "/[^a-z0-9]/", ""),
    0,
    24
  )

  # Consumption plan does not support always_on or VNet integration
  is_consumption = var.sku_name == "Y1"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "function-app"
  })
}

########################################
# Storage Account
########################################
# Required by Azure Functions to store function code, binding state,
# durable task hubs, and function keys. Equivalent to Lambda's S3
# deployment bucket but also serves as runtime infrastructure.

resource "azurerm_storage_account" "this" {
  name                = local.storage_account_name
  resource_group_name = var.resource_group_name
  location            = var.location

  account_tier             = var.storage_account_tier
  account_replication_type = var.storage_account_replication_type

  # Security defaults
  min_tls_version            = "TLS1_2"
  https_traffic_only_enabled = true

  tags = merge(local.common_tags, {
    Name = local.storage_account_name
  })
}

########################################
# App Service Plan
########################################
# Defines the compute tier for the function app. Consumption (Y1)
# is serverless pay-per-use. Elastic Premium (EP*) provides
# pre-warmed instances, VNet integration, and larger instance sizes.

resource "azurerm_service_plan" "this" {
  name                = "${local.full_name}-plan"
  resource_group_name = var.resource_group_name
  location            = var.location

  os_type  = var.os_type
  sku_name = var.sku_name

  tags = merge(local.common_tags, {
    Name = "${local.full_name}-plan"
  })
}

########################################
# Application Insights
########################################
# Optional monitoring and telemetry. Equivalent to Lambda +
# CloudWatch + X-Ray combined. Provides request tracing,
# dependency tracking, live metrics, and failure diagnostics.

resource "azurerm_application_insights" "this" {
  count = var.enable_application_insights ? 1 : 0

  name                = "${local.full_name}-insights"
  resource_group_name = var.resource_group_name
  location            = var.location

  application_type  = var.application_insights_type
  retention_in_days = var.application_insights_retention_days
  workspace_id      = var.log_analytics_workspace_id

  tags = merge(local.common_tags, {
    Name = "${local.full_name}-insights"
  })
}

########################################
# Linux Function App
########################################

resource "azurerm_linux_function_app" "this" {
  name                = local.full_name
  resource_group_name = var.resource_group_name
  location            = var.location

  service_plan_id            = azurerm_service_plan.this.id
  storage_account_name       = azurerm_storage_account.this.name
  storage_account_access_key = azurerm_storage_account.this.primary_access_key

  https_only = var.https_only

  # Application stack configuration
  site_config {
    always_on                              = local.is_consumption ? false : var.always_on
    ftps_state                             = "Disabled"
    elastic_instance_minimum               = local.is_consumption ? null : (var.function_app_scale_limit > 0 ? 1 : null)
    app_scale_limit                        = var.function_app_scale_limit > 0 ? var.function_app_scale_limit : null
    application_insights_connection_string = var.enable_application_insights ? azurerm_application_insights.this[0].connection_string : null
    application_insights_key               = var.enable_application_insights ? azurerm_application_insights.this[0].instrumentation_key : null

    application_stack {
      node_version            = var.runtime_stack == "node" ? var.runtime_version : null
      python_version          = var.runtime_stack == "python" ? var.runtime_version : null
      dotnet_version          = var.runtime_stack == "dotnet" ? var.runtime_version : null
      java_version            = var.runtime_stack == "java" ? var.runtime_version : null
      powershell_core_version = var.runtime_stack == "powershell" ? var.runtime_version : null
    }

    # Built-in app service logging to filesystem
    app_service_logs {
      disk_quota_mb         = 35
      retention_period_days = 7
    }

    # CORS configuration
    dynamic "cors" {
      for_each = length(var.cors_allowed_origins) > 0 ? [1] : []

      content {
        allowed_origins     = var.cors_allowed_origins
        support_credentials = var.cors_support_credentials
      }
    }
  }

  # Application settings (environment variables)
  app_settings = merge(
    var.app_settings,
    {
      # Required for Linux consumption plan
      FUNCTIONS_WORKER_RUNTIME = var.runtime_stack == "dotnet" ? "dotnet-isolated" : var.runtime_stack
    }
  )

  # Managed identity
  dynamic "identity" {
    for_each = var.enable_managed_identity ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = var.identity_type == "UserAssigned" ? var.user_assigned_identity_ids : null
    }
  }

  # VNet integration (outbound traffic)
  virtual_network_subnet_id = local.is_consumption ? null : var.vnet_integration_subnet_id

  tags = merge(local.common_tags, {
    Name = local.full_name
  })

  lifecycle {
    ignore_changes = [
      # Application code deployments managed outside Terraform
      app_settings["WEBSITE_RUN_FROM_PACKAGE"],
      app_settings["HASH"],
    ]
  }
}
