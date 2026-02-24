########################################
# Estimated Monthly Costs (East US)
########################################
#
# MySQL Flexible Server:
#   Burstable B1ms (1 vCore, 2 GB):  ~$14.60/mo
#   General Purpose D2ds v4:          ~$113/mo
#   Memory Optimized E2ds v4:         ~$175/mo
#
# Storage:
#   20 GB (minimum):                  ~$2.40/mo
#   100 GB:                           ~$12/mo
#   1 TB:                             ~$120/mo
#
# IOPS (provisioned above free tier): ~$0.10/IOPS/mo
# High Availability:                  2x compute cost
# Geo-redundant backup:               +50% storage cost
#
# Typical dev (B1ms, 20 GB):         ~$17/mo
# Typical prod (D2ds, 100 GB, HA):   ~$238/mo
# Large prod (E4ds, 512 GB, HA+geo): ~$490/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "mysql-flexible"
  })
}

########################################
# MySQL Flexible Server
########################################

resource "azurerm_mysql_flexible_server" "this" {
  name                = "${var.name_prefix}-mysql"
  resource_group_name = var.resource_group_name
  location            = var.location

  version  = var.mysql_version
  sku_name = var.sku_name

  storage {
    size_gb           = var.storage_size_gb
    iops              = var.iops
    auto_grow_enabled = var.auto_grow_enabled
  }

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
    Name = "${var.name_prefix}-mysql"
  })
}

########################################
# Databases
########################################

resource "azurerm_mysql_flexible_database" "this" {
  for_each = { for db in var.databases : db.name => db }

  name                = each.value.name
  resource_group_name = var.resource_group_name
  server_name         = azurerm_mysql_flexible_server.this.name
  charset             = each.value.charset
  collation           = each.value.collation
}

########################################
# Server Configurations
########################################

resource "azurerm_mysql_flexible_server_configuration" "this" {
  for_each = { for cfg in var.server_configurations : cfg.name => cfg }

  name                = each.value.name
  resource_group_name = var.resource_group_name
  server_name         = azurerm_mysql_flexible_server.this.name
  value               = each.value.value
}

########################################
# Firewall Rules (non-VNet deployments)
########################################

resource "azurerm_mysql_flexible_server_firewall_rule" "this" {
  for_each = { for rule in var.firewall_rules : rule.name => rule }

  name                = each.value.name
  resource_group_name = var.resource_group_name
  server_name         = azurerm_mysql_flexible_server.this.name
  start_ip_address    = each.value.start_ip
  end_ip_address      = each.value.end_ip
}
