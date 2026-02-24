########################################
# Estimated Monthly Costs (East US, LRS)
########################################
#
# Storage Account:       Free (it's a namespace, not a resource)
#
# Storage capacity (LRS, Hot tier):
#   First 50 TB/mo:      $0.018/GB
#   Next 450 TB/mo:      $0.017/GB
#
# Operations:
#   Write (per 10k):     $0.005
#   Read (per 10k):      $0.0004
#   List (per 10k):      $0.005
#
# Data retrieval (Hot):  Free
# Data retrieval (Cool): $0.01/GB
# Data retrieval (Cold): $0.03/GB
#
# Private Endpoint:      $0.01/hr (~$7.20/mo per endpoint) + data
#
# Typical dev (10 GB, Hot, LRS):      ~$0.18/mo
# Typical prod (100 GB, Hot, LRS):    ~$1.80/mo
# Typical prod with private endpoint: ~$9/mo
#

locals {
  # Storage account names must be 3-24 chars, lowercase alphanumeric only
  account_name = lower(replace("${var.name_prefix}sa", "-", ""))

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "storage-account"
  })
}

########################################
# Storage Account
########################################

resource "azurerm_storage_account" "this" {
  name                = local.account_name
  resource_group_name = var.resource_group_name
  location            = var.location

  account_kind             = var.account_kind
  account_tier             = var.account_tier
  account_replication_type = var.replication_type

  access_tier = var.access_tier

  # Security defaults
  https_traffic_only_enabled        = true
  min_tls_version                   = "TLS1_2"
  public_network_access_enabled     = var.enable_public_network_access
  allow_nested_items_to_be_public   = false
  shared_access_key_enabled         = var.enable_shared_access_key
  default_to_oauth_authentication   = !var.enable_shared_access_key

  # Versioning and soft delete for blobs
  blob_properties {
    versioning_enabled = var.enable_blob_versioning

    dynamic "delete_retention_policy" {
      for_each = var.blob_soft_delete_days > 0 ? [1] : []
      content {
        days = var.blob_soft_delete_days
      }
    }

    dynamic "container_delete_retention_policy" {
      for_each = var.container_soft_delete_days > 0 ? [1] : []
      content {
        days = var.container_soft_delete_days
      }
    }

    dynamic "cors_rule" {
      for_each = var.blob_cors_rules
      content {
        allowed_headers    = cors_rule.value.allowed_headers
        allowed_methods    = cors_rule.value.allowed_methods
        allowed_origins    = cors_rule.value.allowed_origins
        exposed_headers    = cors_rule.value.exposed_headers
        max_age_in_seconds = cors_rule.value.max_age_in_seconds
      }
    }
  }

  dynamic "network_rules" {
    for_each = var.enable_public_network_access ? [1] : []

    content {
      default_action             = var.network_default_action
      bypass                     = var.network_bypass
      ip_rules                   = var.network_ip_rules
      virtual_network_subnet_ids = var.network_subnet_ids
    }
  }

  tags = merge(local.common_tags, {
    Name = local.account_name
  })
}

########################################
# Containers
########################################

resource "azurerm_storage_container" "this" {
  for_each = { for c in var.containers : c.name => c }

  name                  = each.value.name
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = each.value.access_type
}

########################################
# Lifecycle Management
########################################

resource "azurerm_storage_management_policy" "this" {
  count = length(var.lifecycle_rules) > 0 ? 1 : 0

  storage_account_id = azurerm_storage_account.this.id

  dynamic "rule" {
    for_each = var.lifecycle_rules

    content {
      name    = rule.value.name
      enabled = true

      filters {
        prefix_match = rule.value.prefix_match
        blob_types   = rule.value.blob_types
      }

      actions {
        dynamic "base_blob" {
          for_each = rule.value.tier_to_cool_after_days != null || rule.value.tier_to_cold_after_days != null || rule.value.tier_to_archive_after_days != null || rule.value.delete_after_days != null ? [1] : []

          content {
            tier_to_cool_after_days_since_modification_greater_than    = rule.value.tier_to_cool_after_days
            tier_to_cold_after_days_since_modification_greater_than    = rule.value.tier_to_cold_after_days
            tier_to_archive_after_days_since_modification_greater_than = rule.value.tier_to_archive_after_days
            delete_after_days_since_modification_greater_than          = rule.value.delete_after_days
          }
        }
      }
    }
  }
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-sa-diag"
  target_resource_id         = "${azurerm_storage_account.this.id}/blobServices/default"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "StorageRead"
  }

  enabled_log {
    category = "StorageWrite"
  }

  enabled_log {
    category = "StorageDelete"
  }

  metric {
    category = "Transaction"
    enabled  = true
  }
}

########################################
# Private Endpoint
########################################

resource "azurerm_private_endpoint" "blob" {
  count = var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.name_prefix}-sa-blob-pe"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name_prefix}-sa-blob-psc"
    private_connection_resource_id = azurerm_storage_account.this.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != null ? [1] : []

    content {
      name                 = "sa-blob-dns-group"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }

  tags = local.common_tags
}
