########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure API Management pricing:
#
# Developer tier (no SLA, dev/test only):  ~$50/mo, 1 unit
# Basic tier (~99.9% SLA):                 ~$147/mo, 1 unit
# Standard tier (~99.9% SLA):              ~$735/mo, 1 unit
# Premium tier (~99.99% SLA, multi-region): ~$2,800/mo, 1 unit
# Consumption tier (serverless):            $3.50/million calls (first 1M free/mo)
#
# Additional units (scale out) = +1x the per-unit cost above
#
# Note: APIM is expensive -- use Consumption tier for low-traffic APIs.
# Developer tier is NOT for production (no SLA).
#
# Typical use cases:
#   Consumption (< 1M calls/mo):  nearly free
#   Basic (internal APIs, SLA):   ~$147/mo
#   Standard (external APIs):     ~$735/mo
#   Premium (enterprise, VNet):   ~$2,800+/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "api-management"
  })
}

########################################
# API Management Service
########################################

resource "azurerm_api_management" "this" {
  name                = "${var.name_prefix}-apim"
  resource_group_name = var.resource_group_name
  location            = var.location
  publisher_name      = var.publisher_name
  publisher_email     = var.publisher_email

  sku_name = "${var.sku_name}_${var.sku_capacity}"

  # Managed identity for Key Vault cert access
  identity {
    type = "SystemAssigned"
  }

  # VNet integration (Developer and Premium only)
  dynamic "virtual_network_configuration" {
    for_each = var.virtual_network_type != "None" ? [1] : []

    content {
      subnet_id = var.subnet_id
    }
  }

  virtual_network_type = var.virtual_network_type

  # Zone redundancy (Premium only)
  zones = var.sku_name == "Premium" ? var.zones : null

  # Public network access
  public_network_access_enabled = var.enable_public_network_access

  # Protocols
  protocols {
    enable_http2 = var.enable_http2
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-apim"
  })
}

########################################
# APIs
########################################

resource "azurerm_api_management_api" "this" {
  for_each = { for a in var.apis : a.name => a }

  name                  = each.value.name
  resource_group_name   = var.resource_group_name
  api_management_name   = azurerm_api_management.this.name
  revision              = each.value.revision
  display_name          = each.value.display_name
  path                  = each.value.path
  protocols             = each.value.protocols
  service_url           = each.value.service_url
  subscription_required = each.value.subscription_required

  dynamic "import" {
    for_each = each.value.openapi_spec_url != null ? [1] : []

    content {
      content_format = "openapi-link"
      content_value  = each.value.openapi_spec_url
    }
  }
}

########################################
# Products
########################################

resource "azurerm_api_management_product" "this" {
  for_each = { for p in var.products : p.product_id => p }

  product_id            = each.value.product_id
  resource_group_name   = var.resource_group_name
  api_management_name   = azurerm_api_management.this.name
  display_name          = each.value.display_name
  description           = each.value.description
  subscription_required = each.value.subscription_required
  approval_required     = each.value.approval_required
  published             = each.value.published
  subscriptions_limit   = each.value.subscriptions_limit
}

########################################
# Named Values (configuration store)
########################################

resource "azurerm_api_management_named_value" "this" {
  for_each = { for v in var.named_values : v.name => v }

  name                = each.value.name
  resource_group_name = var.resource_group_name
  api_management_name = azurerm_api_management.this.name
  display_name        = each.value.display_name
  value               = each.value.secret ? null : each.value.value
  secret              = each.value.secret

  dynamic "value_from_key_vault" {
    for_each = each.value.key_vault_secret_id != null ? [1] : []

    content {
      secret_id = each.value.key_vault_secret_id
    }
  }
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-apim-diag"
  target_resource_id         = azurerm_api_management.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "GatewayLogs"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
