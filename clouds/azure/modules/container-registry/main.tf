########################################
# Estimated Monthly Costs (East US)
########################################
#
# ACR SKU comparison:
#
# | SKU      | Cost/mo | Storage Included | Webhooks | Geo-Replication | Private Link | Zone Redundancy |
# |----------|---------|------------------|----------|-----------------|--------------|-----------------|
# | Basic    | $5      | 10 GB            | 2        | No              | No           | No              |
# | Standard | $20     | 100 GB           | 10       | No              | No           | No              |
# | Premium  | $50     | 500 GB           | 500      | Yes             | Yes          | Yes             |
#
# Additional costs:
#   Storage overage:      ~$0.003/GB/day (Basic/Standard), ~$0.003/GB/day (Premium)
#   Geo-replication:      ~$50/mo per additional region (Premium only)
#   Build tasks (ACR Tasks): $0.0001/vCPU-second
#   Private endpoints:    ~$7.30/mo per endpoint + $0.01/GB processed
#
# Typical monthly totals:
#   Dev (Basic):                        ~$5/mo
#   Staging (Standard):                 ~$20/mo
#   Prod (Premium, 1 geo-replica):      ~$100/mo
#   Prod (Premium, 2 geo-replicas):     ~$150/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "container-registry"
  })

  # ACR names must be alphanumeric only (3-50 chars, no hyphens or underscores)
  registry_name = replace(var.name_prefix, "/[^a-zA-Z0-9]/", "")
}

########################################
# Container Registry
########################################

resource "azurerm_container_registry" "this" {
  name                = local.registry_name
  resource_group_name = var.resource_group_name
  location            = var.location

  sku                           = var.sku
  admin_enabled                 = var.admin_enabled
  public_network_access_enabled = var.public_network_access_enabled
  zone_redundancy_enabled       = var.sku == "Premium" ? var.zone_redundancy_enabled : false
  retention_policy_in_days      = var.sku == "Premium" ? var.retention_policy_days : null

  # Geo-replication (Premium SKU only)
  dynamic "georeplications" {
    for_each = var.sku == "Premium" ? var.georeplications : []

    content {
      location                = georeplications.value.location
      zone_redundancy_enabled = georeplications.value.zone_redundancy_enabled
      tags                    = georeplications.value.tags
    }
  }

  # Network rules (Premium SKU only)
  dynamic "network_rule_set" {
    for_each = var.sku == "Premium" && var.network_rule_set != null ? [var.network_rule_set] : []

    content {
      default_action = network_rule_set.value.default_action

      dynamic "ip_rule" {
        for_each = network_rule_set.value.ip_rules

        content {
          action   = "Allow"
          ip_range = ip_rule.value
        }
      }

      dynamic "virtual_network" {
        for_each = network_rule_set.value.virtual_network_subnet_ids

        content {
          action    = "Allow"
          subnet_id = virtual_network.value
        }
      }
    }
  }

  # Encryption with customer-managed key (Premium SKU only)
  dynamic "encryption" {
    for_each = var.sku == "Premium" && var.encryption != null ? [var.encryption] : []

    content {
      key_vault_key_id   = encryption.value.key_vault_key_id
      identity_client_id = encryption.value.identity_client_id
    }
  }

  tags = merge(local.common_tags, {
    Name = local.registry_name
  })
}
