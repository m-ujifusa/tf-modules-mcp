########################################
# Estimated Monthly Costs (East US)
########################################
#
# PostgreSQL Flexible Server:
#   Burstable B1ms (1 vCore, 2 GB):  ~$14.60/mo
#   General Purpose D2s v3:           ~$113/mo
#   Memory Optimized E2ds v4:         ~$175/mo
#
# Storage:
#   32 GB (minimum):                  ~$3.84/mo
#   128 GB:                           ~$15.36/mo
#   1 TB:                             ~$122/mo
#
# High Availability (SameZone):       2x compute cost
# High Availability (ZoneRedundant):  2x compute cost
#
# Backup (7 days, LRS):              Included up to server size
# Geo-redundant backup:              +50% storage cost
#
# Typical dev (B1ms, 32 GB):         ~$18/mo
# Typical prod (D4s, 128 GB, HA):    ~$242/mo
# Large prod (E4ds, 512 GB, HA+geo): ~$480/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "postgresql-flexible"
  })
}

########################################
# PostgreSQL Flexible Server
########################################

resource "azurerm_postgresql_flexible_server" "this" {
  name                = "${var.name_prefix}-psql"
  resource_group_name = var.resource_group_name
  location            = var.location

  version  = var.pg_version
  sku_name = var.sku_name

  storage_mb = var.storage_mb

  administrator_login    = var.admin_username
  administrator_password = var.admin_password

  # VNet injection (optional — null for public access)
  delegated_subnet_id = var.delegated_subnet_id
  private_dns_zone_id = var.private_dns_zone_id

  # Backup
  backup_retention_days        = var.backup_retention_days
  geo_redundant_backup_enabled = var.geo_redundant_backup

  # Availability zone
  zone = var.zone

  # High availability (only when not Disabled)
  dynamic "high_availability" {
    for_each = var.ha_mode != "Disabled" ? [1] : []

    content {
      mode                      = var.ha_mode
      standby_availability_zone = var.standby_az
    }
  }

  # Maintenance window (Sunday 02:00 by default)
  maintenance_window {
    day_of_week  = 0
    start_hour   = 2
    start_minute = 0
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-psql"
  })
}

########################################
# Databases
########################################

resource "azurerm_postgresql_flexible_server_database" "this" {
  for_each = { for db in var.databases : db.name => db }

  name      = each.value.name
  server_id = azurerm_postgresql_flexible_server.this.id
  charset   = each.value.charset
  collation = each.value.collation
}

########################################
# Server Configurations
########################################

resource "azurerm_postgresql_flexible_server_configuration" "this" {
  for_each = { for cfg in var.server_configurations : cfg.name => cfg }

  name      = each.value.name
  server_id = azurerm_postgresql_flexible_server.this.id
  value     = each.value.value
}

########################################
# Firewall Rules (non-VNet deployments)
########################################

resource "azurerm_postgresql_flexible_server_firewall_rule" "this" {
  for_each = { for rule in var.firewall_rules : rule.name => rule }

  name             = each.value.name
  server_id        = azurerm_postgresql_flexible_server.this.id
  start_ip_address = each.value.start_ip
  end_ip_address   = each.value.end_ip
}
