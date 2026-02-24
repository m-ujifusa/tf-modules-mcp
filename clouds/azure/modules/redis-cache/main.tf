########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure Cache for Redis pricing (per instance):
#
# Basic (single node, no SLA, dev only):
#   C0 (250 MB):  ~$16/mo
#   C1 (1 GB):    ~$55/mo
#   C2 (6 GB):    ~$121/mo
#
# Standard (two nodes, ~99.9% SLA):
#   C0 (250 MB):  ~$32/mo
#   C1 (1 GB):    ~$110/mo
#   C2 (6 GB):    ~$242/mo
#   C3 (13 GB):   ~$484/mo
#
# Premium (clustering, geo-replication, persistence, VNet injection):
#   P1 (6 GB):    ~$422/mo
#   P2 (13 GB):   ~$843/mo
#   P3 (26 GB):   ~$1,686/mo
#
# Private Endpoint: $0.01/hr (~$7.20/mo) + data
#
# Note: Premium tier required for private endpoints, clustering, and persistence.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "redis-cache"
  })
}

########################################
# Azure Cache for Redis
########################################

resource "azurerm_redis_cache" "this" {
  name                = "${var.name_prefix}-redis"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku_name = var.sku_name
  family   = var.family
  capacity = var.capacity

  # Security
  minimum_tls_version           = "1.2"
  public_network_access_enabled = var.enable_public_network_access
  non_ssl_port_enabled          = false

  # Clustering (Premium only)
  shard_count = var.sku_name == "Premium" ? var.shard_count : null

  # Replication zones (Premium only)
  zones = var.sku_name == "Premium" ? var.zones : null

  redis_configuration {
    # Persistence (Premium only)
    rdb_backup_enabled            = var.sku_name == "Premium" ? var.enable_rdb_backup : false
    rdb_backup_frequency          = var.sku_name == "Premium" && var.enable_rdb_backup ? var.rdb_backup_frequency_minutes : null
    rdb_backup_max_snapshot_count = var.sku_name == "Premium" && var.enable_rdb_backup ? var.rdb_max_snapshots : null
    rdb_storage_connection_string = var.sku_name == "Premium" && var.enable_rdb_backup ? var.rdb_storage_connection_string : null

    aof_backup_enabled            = var.sku_name == "Premium" ? var.enable_aof_backup : false
    aof_storage_connection_string_0 = var.sku_name == "Premium" && var.enable_aof_backup ? var.aof_storage_connection_string : null

    # Security
    enable_authentication = true

    # Eviction policy
    maxmemory_policy = var.maxmemory_policy
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-redis"
  })
}

########################################
# Firewall Rules
########################################

resource "azurerm_redis_firewall_rule" "this" {
  for_each = { for r in var.firewall_rules : r.name => r }

  name                = each.value.name
  redis_cache_name    = azurerm_redis_cache.this.name
  resource_group_name = var.resource_group_name
  start_ip            = each.value.start_ip
  end_ip              = each.value.end_ip
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-redis-diag"
  target_resource_id         = azurerm_redis_cache.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "ConnectedClientList"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

########################################
# Private Endpoint (Premium only)
########################################

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.name_prefix}-redis-pe"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name_prefix}-redis-psc"
    private_connection_resource_id = azurerm_redis_cache.this.id
    subresource_names              = ["redisCache"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != null ? [1] : []

    content {
      name                 = "redis-dns-group"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }

  tags = local.common_tags
}
