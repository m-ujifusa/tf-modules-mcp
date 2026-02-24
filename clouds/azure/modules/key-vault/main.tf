########################################
# Estimated Monthly Costs (East US)
########################################
#
# Key Vault (Standard tier):
#   Secrets operations:    $0.03 per 10,000 operations
#   Certificate operations: $3.00 per renewal + $0.03/10k other ops
#   Key operations (RSA):  $0.03 per 10,000 operations
#
# Key Vault (Premium tier — HSM-backed keys):
#   HSM-protected key:     $1.00/key/month
#   Operations:            $0.03 per 10,000
#
# Private Endpoint:        $0.01/hr (~$7.20/mo) + data processing
#
# Typical dev (Standard, low ops):    < $1/mo
# Typical prod (Standard + endpoint): ~$8-10/mo
# Compliance (Premium + endpoint):    ~$10-15/mo per HSM key
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "key-vault"
  })
}

########################################
# Key Vault
########################################

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "this" {
  name                = "${var.name_prefix}-kv"
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = data.azurerm_client_config.current.tenant_id

  sku_name = var.sku_name

  # Soft delete and purge protection
  soft_delete_retention_days = var.soft_delete_retention_days
  purge_protection_enabled   = var.enable_purge_protection

  # Public network access
  public_network_access_enabled = var.enable_public_network_access

  # RBAC vs access policies
  enable_rbac_authorization = var.enable_rbac_authorization

  dynamic "network_acls" {
    for_each = var.enable_public_network_access ? [1] : []

    content {
      default_action             = var.network_acls_default_action
      bypass                     = var.network_acls_bypass
      ip_rules                   = var.network_acls_ip_rules
      virtual_network_subnet_ids = var.network_acls_subnet_ids
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-kv"
  })
}

########################################
# Access Policies (when RBAC is disabled)
########################################
#
# Access policies are the legacy authorization model. RBAC is preferred for
# new deployments as it integrates with Azure AD and supports PIM.
# Set enable_rbac_authorization = true and assign roles via azurerm_role_assignment.
#

resource "azurerm_key_vault_access_policy" "this" {
  for_each = var.enable_rbac_authorization ? {} : { for p in var.access_policies : p.object_id => p }

  key_vault_id = azurerm_key_vault.this.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = each.value.object_id

  key_permissions         = each.value.key_permissions
  secret_permissions      = each.value.secret_permissions
  certificate_permissions = each.value.certificate_permissions
  storage_permissions     = each.value.storage_permissions
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-kv-diag"
  target_resource_id         = azurerm_key_vault.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AuditEvent"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

########################################
# Private Endpoint
########################################

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.name_prefix}-kv-pe"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name_prefix}-kv-psc"
    private_connection_resource_id = azurerm_key_vault.this.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != null ? [1] : []

    content {
      name                 = "kv-dns-group"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }

  tags = local.common_tags
}
