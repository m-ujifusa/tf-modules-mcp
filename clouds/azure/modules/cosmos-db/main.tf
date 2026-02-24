########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure Cosmos DB (NoSQL API) -- Serverless vs Provisioned
#
# Serverless (pay-per-operation):
#   Request Units:      $0.25 per million RUs consumed
#   Storage:            $0.25/GB/mo
#   Best for:           Dev, variable/bursty workloads, < 5 GB data
#
# Provisioned throughput (manual or autoscale):
#   100 RU/s manual:    ~$5.84/mo
#   100-1000 RU/s autoscale: ~$8.77/mo (autoscale billed at max reached)
#   1000 RU/s manual:   ~$58.40/mo
#
# Multi-region write (adds per-region replication cost):
#   Each additional write region: same cost as primary throughput × region multiplier
#
# Storage:              $0.25/GB/mo (all tiers)
# Backup:               $0.12/GB/mo (periodic), free for PITR
#
# Examples:
#   Dev serverless (< 1M RUs/day, 1 GB):    ~$1-5/mo
#   Small prod (1000 RU/s autoscale, 10 GB): ~$15/mo
#   Large prod (10k RU/s, multi-region):     ~$600+/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cosmos-db"
  })
}

########################################
# Cosmos DB Account
########################################

resource "azurerm_cosmosdb_account" "this" {
  name                = "${var.name_prefix}-cosmos"
  resource_group_name = var.resource_group_name
  location            = var.location
  offer_type          = "Standard"
  kind                = var.api_kind

  # Consistency
  consistency_policy {
    consistency_level       = var.consistency_level
    max_interval_in_seconds = var.consistency_level == "BoundedStaleness" ? var.max_interval_in_seconds : null
    max_staleness_prefix    = var.consistency_level == "BoundedStaleness" ? var.max_staleness_prefix : null
  }

  # Capacity mode
  capacity {
    total_throughput_limit = var.capacity_mode == "Serverless" ? -1 : var.total_throughput_limit
  }

  # Geo-redundancy and write regions
  dynamic "geo_location" {
    for_each = var.geo_locations

    content {
      location          = geo_location.value.location
      failover_priority = geo_location.value.failover_priority
      zone_redundant    = geo_location.value.zone_redundant
    }
  }

  # Multi-region writes
  multiple_write_locations_enabled = var.enable_multiple_write_locations

  # Automatic failover
  automatic_failover_enabled = !var.enable_multiple_write_locations && length(var.geo_locations) > 1

  # Network
  public_network_access_enabled = var.enable_public_network_access

  dynamic "virtual_network_rule" {
    for_each = { for r in var.virtual_network_rules : r.subnet_id => r }

    content {
      id                                   = virtual_network_rule.value.subnet_id
      ignore_missing_vnet_service_endpoint = false
    }
  }

  ip_range_filter = join(",", var.ip_range_filter)

  # Backups
  backup {
    type                = var.backup_type
    interval_in_minutes = var.backup_type == "Periodic" ? var.backup_interval_minutes : null
    retention_in_hours  = var.backup_type == "Periodic" ? var.backup_retention_hours : null
    storage_redundancy  = var.backup_storage_redundancy
  }

  # Security
  is_virtual_network_filter_enabled       = length(var.virtual_network_rules) > 0
  local_authentication_disabled           = var.disable_local_auth
  default_identity_type                   = "FirstPartyIdentity"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-cosmos"
  })
}

########################################
# SQL (NoSQL) Database
########################################

resource "azurerm_cosmosdb_sql_database" "this" {
  count = var.api_kind == "GlobalDocumentDB" ? 1 : 0

  name                = var.database_name
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.this.name

  dynamic "autoscale_settings" {
    for_each = var.database_autoscale_max_throughput != null ? [1] : []

    content {
      max_throughput = var.database_autoscale_max_throughput
    }
  }

  throughput = var.database_autoscale_max_throughput == null && var.capacity_mode != "Serverless" ? var.database_throughput : null
}

########################################
# SQL (NoSQL) Containers
########################################

resource "azurerm_cosmosdb_sql_container" "this" {
  for_each = var.api_kind == "GlobalDocumentDB" ? { for c in var.containers : c.name => c } : {}

  name                = each.value.name
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.this.name
  database_name       = azurerm_cosmosdb_sql_database.this[0].name
  partition_key_paths = each.value.partition_key_paths

  default_ttl = each.value.default_ttl

  dynamic "autoscale_settings" {
    for_each = each.value.autoscale_max_throughput != null ? [1] : []

    content {
      max_throughput = each.value.autoscale_max_throughput
    }
  }

  throughput = each.value.autoscale_max_throughput == null && var.capacity_mode != "Serverless" ? each.value.throughput : null

  dynamic "index_policy" {
    for_each = length(each.value.included_paths) > 0 || length(each.value.excluded_paths) > 0 ? [1] : []

    content {
      indexing_mode = "consistent"

      dynamic "included_path" {
        for_each = each.value.included_paths
        content { path = included_path.value }
      }

      dynamic "excluded_path" {
        for_each = each.value.excluded_paths
        content { path = excluded_path.value }
      }
    }
  }
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-cosmos-diag"
  target_resource_id         = azurerm_cosmosdb_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "DataPlaneRequests"
  }

  enabled_log {
    category = "QueryRuntimeStatistics"
  }

  metric {
    category = "Requests"
    enabled  = true
  }
}

########################################
# Private Endpoint
########################################

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.name_prefix}-cosmos-pe"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name_prefix}-cosmos-psc"
    private_connection_resource_id = azurerm_cosmosdb_account.this.id
    subresource_names              = ["Sql"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != null ? [1] : []

    content {
      name                 = "cosmos-dns-group"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }

  tags = local.common_tags
}
