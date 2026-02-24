########################################
# Function App Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US):
#
# | Configuration               | Plan   | App Insights | Storage | Total/mo  | Use Case                        |
# |-----------------------------|--------|--------------|---------|-----------|----------------------------------|
# | Consumption, no monitoring  | Y1     | $0           | ~$1     | ~$0-1*    | Testing, prototyping             |
# | Consumption + App Insights  | Y1     | ~$0-5        | ~$1     | ~$1-6*    | Dev, lightweight APIs            |
# | Elastic Premium EP1         | ~$146  | ~$5-15       | ~$1     | ~$152-162 | Production, VNet, always-on      |
# | Elastic Premium EP2         | ~$292  | ~$10-30      | ~$1     | ~$303-323 | High-memory production workloads |
# | Dedicated Standard S1       | ~$73   | ~$5-15       | ~$1     | ~$79-89   | Non-serverless production        |
#
# *Consumption plan: first 1M executions + 400K GB-seconds free per month.
# App Insights: first 5 GB/mo ingestion free.
#

########################################
# HTTP API Handler -- ~$0-5/mo (Consumption)
########################################
# Lightweight HTTP-triggered function behind API Management or
# direct invocation. Pay-per-use on Consumption plan.
# Azure equivalent of a Lambda behind API Gateway.

module "func_api_handler" {
  source = "../"

  name_prefix         = "myapp-prod"
  function_name       = "api-handler"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name        = "Y1"
  runtime_stack   = "python"
  runtime_version = "3.11"

  app_settings = {
    COSMOS_DB_ENDPOINT = "https://myapp-cosmos.documents.azure.com:443/"
    CACHE_TTL_SECONDS  = "300"
  }

  enable_application_insights = true
  enable_managed_identity     = true
  https_only                  = true

  cors_allowed_origins = ["https://myapp.example.com"]

  tags = {
    Environment = "production"
  }
}

########################################
# Event Processor -- ~$2-10/mo (Consumption)
########################################
# Processes messages from Service Bus or Event Hub. Higher volume,
# moderate compute. Equivalent to Lambda + SQS.

module "func_event_processor" {
  source = "../"

  name_prefix         = "myapp-prod"
  function_name       = "order-processor"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name        = "Y1"
  runtime_stack   = "node"
  runtime_version = "20"

  app_settings = {
    SERVICE_BUS_CONNECTION = "@Microsoft.KeyVault(SecretUri=https://myapp-kv.vault.azure.net/secrets/sb-connection/)"
    MAX_RETRY_COUNT        = "3"
  }

  enable_application_insights         = true
  application_insights_retention_days = 90
  log_analytics_workspace_id          = azurerm_log_analytics_workspace.example.id

  enable_managed_identity = true

  tags = {
    Environment = "production"
  }
}

########################################
# Scheduled Timer Job -- ~$0/mo (free tier)
########################################
# Runs on a CRON schedule. Minimal cost for low-frequency
# invocations. Equivalent to Lambda + EventBridge scheduled rule.

module "func_cron_job" {
  source = "../"

  name_prefix         = "myapp-prod"
  function_name       = "db-cleanup"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name        = "Y1"
  runtime_stack   = "python"
  runtime_version = "3.11"

  app_settings = {
    COSMOS_DB_ENDPOINT = "https://myapp-cosmos.documents.azure.com:443/"
    MAX_AGE_HOURS      = "24"
    DRY_RUN            = "false"
  }

  enable_application_insights = false # Low-volume, skip telemetry cost
  enable_managed_identity     = true

  tags = {
    Environment = "production"
  }
}

########################################
# VNet-Integrated Function -- ~$152-162/mo (EP1)
########################################
# Elastic Premium plan with VNet integration for accessing
# private resources (SQL, Cosmos, Redis). Equivalent to
# Lambda in a VPC with provisioned concurrency.
#
# Note: VNet integration requires EP* or dedicated (S1+) plan.
# The subnet must be delegated to Microsoft.Web/serverFarms.

module "func_vpc_integrated" {
  source = "../"

  name_prefix         = "myapp-prod"
  function_name       = "data-sync"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name        = "EP1"
  runtime_stack   = "dotnet"
  runtime_version = "8"

  always_on                = true
  function_app_scale_limit = 5

  app_settings = {
    SQL_CONNECTION_STRING = "@Microsoft.KeyVault(SecretUri=https://myapp-kv.vault.azure.net/secrets/sql-connection/)"
    STORAGE_ACCOUNT_NAME  = "myappstorage"
  }

  # VNet integration for private resource access
  vnet_integration_subnet_id = module.vnet.private_subnet_ids[0]

  enable_application_insights         = true
  application_insights_retention_days = 90
  log_analytics_workspace_id          = azurerm_log_analytics_workspace.example.id

  enable_managed_identity = true

  tags = {
    Environment = "production"
  }
}

########################################
# .NET API with User-Assigned Identity -- ~$152/mo (EP1)
########################################
# Uses a user-assigned managed identity for cross-service
# authentication. Identity can be shared across multiple
# function apps and other Azure resources.

module "func_dotnet_api" {
  source = "../"

  name_prefix         = "myapp-prod"
  function_name       = "graphql-api"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name        = "EP1"
  runtime_stack   = "dotnet"
  runtime_version = "8"

  always_on = true

  app_settings = {
    ASPNETCORE_ENVIRONMENT = "Production"
    COSMOS_DB_ENDPOINT     = "https://myapp-cosmos.documents.azure.com:443/"
  }

  enable_managed_identity    = true
  identity_type              = "UserAssigned"
  user_assigned_identity_ids = [azurerm_user_assigned_identity.shared.id]

  enable_application_insights         = true
  application_insights_retention_days = 90
  log_analytics_workspace_id          = azurerm_log_analytics_workspace.example.id

  cors_allowed_origins     = ["https://myapp.example.com", "https://admin.example.com"]
  cors_support_credentials = true

  tags = {
    Environment = "production"
  }
}

########################################
# Dev/Test Minimal -- ~$0-1/mo
########################################
# Minimal configuration for development and testing.
# No monitoring, no identity, no VNet.

module "func_dev_minimal" {
  source = "../"

  name_prefix         = "myapp-dev"
  function_name       = "test-func"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name        = "Y1"
  runtime_stack   = "node"
  runtime_version = "20"

  app_settings = {
    NODE_ENV = "development"
  }

  enable_application_insights = false
  enable_managed_identity     = false
  https_only                  = true

  tags = {
    Environment = "dev"
  }
}
