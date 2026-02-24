########################################
# PostgreSQL Flexible Server Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo  | Use case                                |
# |--------------------------------------------|----------|-----------------------------------------|
# | Burstable B1ms, 32 GB, no HA              | ~$18     | Dev/test, low traffic                   |
# | General Purpose D2s, 64 GB, VNet, no HA   | ~$130    | Production, moderate load               |
# | General Purpose D4s, 128 GB, ZoneRedundant | ~$242    | Production, HA, high availability       |
#

########################################
# Dev -- Burstable, public access (firewall restricted)
########################################

module "psql_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  pg_version = "16"
  sku_name   = "B_Standard_B1ms"
  storage_mb = 32768

  admin_username = "psqladmin"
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

module "psql_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  pg_version = "16"
  sku_name   = "GP_Standard_D2s_v3"
  storage_mb = 65536 # 64 GB

  admin_username = "psqladmin"
  admin_password = var.db_password

  # VNet injection — requires delegated subnet and private DNS zone
  delegated_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id = module.dns_psql.zone_id

  backup_retention_days = 14
  geo_redundant_backup  = false
  ha_mode               = "Disabled"
  zone                  = "1"

  databases = [
    { name = "appdb" },
    { name = "analyticsdb" }
  ]

  server_configurations = [
    { name = "max_connections", value = "200" },
    { name = "log_min_duration_statement", value = "1000" }
  ]

  tags = {
    Environment = "production"
    CostCenter  = "data-789"
  }
}

########################################
# HA Production -- Zone Redundant HA, geo backup
########################################

module "psql_ha" {
  source = "../"

  name_prefix         = "myapp-ha"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  pg_version = "16"
  sku_name   = "GP_Standard_D4s_v3"
  storage_mb = 131072 # 128 GB

  admin_username = "psqladmin"
  admin_password = var.db_password

  delegated_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id = module.dns_psql.zone_id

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
