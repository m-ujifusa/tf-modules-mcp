########################################
# MySQL Flexible Server Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo  | Use case                                  |
# |--------------------------------------------|----------|-------------------------------------------|
# | Burstable B1ms, 20 GB, no HA              | ~$17     | Dev/test, low traffic                     |
# | General Purpose D2ds, 100 GB, VNet        | ~$128    | Production, moderate load                 |
# | General Purpose D4ds, 256 GB, ZoneRedundant| ~$255    | Production, HA, high availability         |
#

########################################
# Dev -- Burstable, public access (firewall restricted)
########################################

module "mysql_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  mysql_version     = "8.0.21"
  sku_name          = "B_Standard_B1ms"
  storage_size_gb   = 20
  iops              = 396
  auto_grow_enabled = true

  admin_username = "mysqladmin"
  admin_password = var.db_password

  backup_retention_days = 7
  geo_redundant_backup  = false
  ha_mode               = "Disabled"

  databases = [
    { name = "appdb" }
  ]

  # Firewall: allow Azure services and office IP
  firewall_rules = [
    { name = "azure-services", start_ip = "0.0.0.0", end_ip = "0.0.0.0" },
    { name = "office", start_ip = "203.0.113.0", end_ip = "203.0.113.255" }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- VNet injected, General Purpose, no HA
########################################

module "mysql_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  mysql_version     = "8.0.21"
  sku_name          = "GP_Standard_D2ds_v4"
  storage_size_gb   = 100
  iops              = 900
  auto_grow_enabled = true

  admin_username = "mysqladmin"
  admin_password = var.db_password

  # VNet injection
  delegated_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id = module.dns_mysql.zone_id

  backup_retention_days = 14
  geo_redundant_backup  = false
  ha_mode               = "Disabled"
  zone                  = "1"

  databases = [
    { name = "appdb" },
    { name = "cachedb" }
  ]

  server_configurations = [
    { name = "max_connections", value = "200" },
    { name = "slow_query_log", value = "ON" }
  ]

  tags = {
    Environment = "production"
    CostCenter  = "data-789"
  }
}

########################################
# HA Production -- Zone Redundant HA, geo backup
########################################

module "mysql_ha" {
  source = "../"

  name_prefix         = "myapp-ha"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  mysql_version     = "8.0.21"
  sku_name          = "GP_Standard_D4ds_v4"
  storage_size_gb   = 256
  iops              = 2400
  auto_grow_enabled = true

  admin_username = "mysqladmin"
  admin_password = var.db_password

  delegated_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id = module.dns_mysql.zone_id

  backup_retention_days = 35
  geo_redundant_backup  = true
  ha_mode               = "ZoneRedundant"
  zone                  = "1"
  standby_az            = "3"

  databases = [
    { name = "appdb" }
  ]

  tags = {
    Environment = "production"
    Tier        = "critical"
  }
}
