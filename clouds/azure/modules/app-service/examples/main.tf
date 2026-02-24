########################################
# App Service Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo  | Use case                                    |
# |--------------------------------------------|----------|---------------------------------------------|
# | B1 Linux Python (dev)                      | ~$13     | Dev/test Python API                         |
# | P1v3 Linux Node, VNet integration (prod)   | ~$124    | Production API with private backend access  |
# | P1v3 Windows .NET, zone-balanced (HA prod) | ~$372    | HA production, 3 zones minimum              |
#

########################################
# Dev -- Basic B1, Python 3.12
########################################

module "app_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name = "B1"
  os_type  = "Linux"

  runtime = {
    type    = "PYTHON"
    version = "3.12"
  }

  app_settings = {
    ENVIRONMENT     = "dev"
    LOG_LEVEL       = "DEBUG"
  }

  tags = {
    Environment = "dev"
  }
}

########################################
# Production Linux -- P1v3, Node, VNet integration
########################################

module "app_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name = "P1v3"
  os_type  = "Linux"

  runtime = {
    type    = "NODE"
    version = "20-lts"
  }

  app_settings = {
    ENVIRONMENT         = "production"
    DATABASE_URL        = "@Microsoft.KeyVault(VaultName=myapp-prod-kv;SecretName=db-url)"
    APPLICATIONINSIGHTS_CONNECTION_STRING = "@Microsoft.KeyVault(VaultName=myapp-prod-kv;SecretName=ai-conn)"
  }

  # Route outbound traffic through VNet to reach private backends
  vnet_integration_subnet_id = module.vnet.app_subnet_ids[0]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "app-101"
  }
}

########################################
# HA Production Windows -- P1v3, .NET, zone-balanced
########################################

module "app_ha" {
  source = "../"

  name_prefix         = "myapp-ha"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  # Zone balancing requires Premium SKU and exactly 3 instances
  sku_name = "P1v3"
  os_type  = "Windows"

  runtime = {
    type    = "DOTNET"
    version = "v8.0"
  }

  app_settings = {
    ENVIRONMENT = "production"
  }

  vnet_integration_subnet_id = module.vnet.app_subnet_ids[0]

  custom_hostnames = ["api.example.com"]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    Tier        = "critical"
  }
}
