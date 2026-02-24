########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure Cognitive Services / Azure AI Services:
#
# OpenAI (kind="OpenAI"):
#   GPT-4o (input):        $5.00 per 1M tokens
#   GPT-4o (output):       $15.00 per 1M tokens
#   GPT-4o mini (input):   $0.15 per 1M tokens
#   Embeddings (ada-002):  $0.10 per 1M tokens
#   S0 SKU required for OpenAI
#
# Text Analytics (kind="TextAnalytics"):
#   Free (F0):             5,000 transactions/mo free
#   Standard (S0):         $1.50 per 1,000 transactions
#
# Computer Vision (kind="ComputerVision"):
#   Free (F0):             5,000 transactions/mo free
#   Standard (S1):         $1.00 per 1,000 transactions
#
# Speech Services (kind="SpeechServices"):
#   Speech to Text:        $1.00 per hour of audio
#   Text to Speech:        $4.00 per 1M characters
#
# Private Endpoint:        $0.01/hr (~$7.20/mo) + data processing
#
# Typical dev (F0 where available):    $0-5/mo
# Typical OpenAI prod (S0):           Usage-based (no flat rate)
# Prod with private endpoint:          +~$7/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cognitive-services"
  })

  # Network ACLs are needed when IP ranges or subnet IDs are specified
  has_network_acls = length(var.allowed_ip_ranges) > 0 || length(var.allowed_subnet_ids) > 0
}

########################################
# Cognitive Services Account
########################################

resource "azurerm_cognitive_account" "this" {
  name                = "${var.name_prefix}-${var.kind}"
  resource_group_name = var.resource_group_name
  location            = var.location

  kind     = var.kind
  sku_name = var.sku_name

  # Custom subdomain required for OpenAI, private endpoints, and some kinds
  custom_subdomain_name = var.custom_subdomain_name

  # Security defaults — disable public access and local auth
  public_network_access_enabled = var.public_network_access_enabled
  local_auth_enabled            = var.local_auth_enabled

  # Network ACLs (only when IP or subnet restrictions are specified)
  dynamic "network_acls" {
    for_each = local.has_network_acls ? [1] : []

    content {
      default_action = "Deny"
      ip_rules       = var.allowed_ip_ranges

      dynamic "virtual_network_rules" {
        for_each = var.allowed_subnet_ids

        content {
          subnet_id = virtual_network_rules.value
        }
      }
    }
  }

  # Customer-managed key encryption
  dynamic "customer_managed_key" {
    for_each = var.cmk_key_vault_key_id != null ? [1] : []

    content {
      key_vault_key_id   = var.cmk_key_vault_key_id
      identity_client_id = null # Uses system-assigned identity
    }
  }

  identity {
    type = "SystemAssigned"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${var.kind}"
  })
}

########################################
# Private Endpoint
########################################

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.name_prefix}-${lower(var.kind)}-pe"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name_prefix}-${lower(var.kind)}-psc"
    private_connection_resource_id = azurerm_cognitive_account.this.id
    subresource_names              = ["account"]
    is_manual_connection           = false
  }

  tags = local.common_tags
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-${lower(var.kind)}-diag"
  target_resource_id         = azurerm_cognitive_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "Audit"
  }

  enabled_log {
    category = "RequestResponse"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
