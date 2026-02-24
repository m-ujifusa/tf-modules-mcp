########################################
# SQL Database Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo     | Use case                              |
# |--------------------------------------------|-------------|---------------------------------------|
# | Serverless GP_S_Gen5_1, autopause 60min    | ~$2-10      | Dev/test, variable workloads          |
# | General Purpose GP_Gen5_2, 32 GB           | ~$252       | Small production                      |
# | General Purpose GP_Gen5_4, 100 GB          | ~$509       | Mid production                        |
# | Business Critical BC_Gen5_2                | ~$746       | High availability, in-memory OLTP     |
#

########################################
# Dev -- serverless, public access, autopauses when idle
########################################

module "sql_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  administrator_login          = "sqladmin"
  administrator_login_password = var.sql_admin_password

  entra_admin_login     = "myapp-dev-admins"
  entra_admin_object_id = var.entra_admin_object_id

  sku_name                  = "GP_S_Gen5_1" # Serverless, 1 vCore max
  max_size_gb               = 10
  auto_pause_delay_minutes  = 60             # Autopause after 60min idle
  min_capacity              = 0.5            # Scale down to 0.5 vCores

  disable_sql_auth             = false        # Allow SQL auth in dev
  enable_public_network_access = true

  firewall_rules = [
    {
      name     = "office"
      start_ip = "203.0.113.0"
      end_ip   = "203.0.113.255"
    }
  ]

  pitr_backup_retention_days = 7
  enable_geo_backup          = false

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- private endpoint, Entra-only auth
########################################

module "sql_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  administrator_login          = "sqladmin"
  administrator_login_password = var.sql_admin_password  # Still required by Azure

  entra_admin_login     = "myapp-prod-dba-group"
  entra_admin_object_id = var.entra_dba_group_object_id

  disable_sql_auth             = true   # Entra-only
  enable_public_network_access = false  # Private endpoint only

  sku_name    = "GP_Gen5_2" # General Purpose, 2 vCores provisioned
  max_size_gb = 32

  pitr_backup_retention_days = 35
  pitr_backup_interval_hours = 12
  enable_geo_backup          = true

  # Monthly backup kept 12 months, yearly kept 3 years
  ltr_monthly_retention = "P12M"
  ltr_yearly_retention  = "P3Y"
  ltr_week_of_year      = 1

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_sql.zone_id

  enable_threat_detection         = true
  threat_detection_emails         = ["dba@example.com"]
  threat_detection_retention_days = 90

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "data-789"
  }
}

########################################
# DNS zone for SQL private endpoint
########################################

module "dns_sql" {
  source = "../private-dns-zone"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  zone_name           = "privatelink.database.windows.net"

  vnet_links = [
    {
      name    = "myapp-prod-vnet-link"
      vnet_id = module.vnet.vnet_id
    }
  ]

  tags = {
    Environment = "production"
  }
}
