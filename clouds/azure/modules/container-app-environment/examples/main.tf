########################################
# Container App Environment -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US, environment only):
#
# | Configuration                       | Environment | Log Analytics | Total        |
# |-------------------------------------|-------------|---------------|--------------|
# | Dev (no VNet, auto log workspace)   | $0          | ~$5-15        | ~$5-15/mo    |
# | Staging (VNet, shared log workspace)| $0          | $0 (shared)   | ~$0/mo       |
# | Prod (VNet, zone-redundant, logs)   | $0          | ~$20-80       | ~$20-80/mo   |
#
# Container App compute costs are separate -- see container-app module.
#

########################################
# Dev -- ~$5-15/mo (log ingestion only)
########################################
# No VNet integration, auto-created Log Analytics workspace.
# Good for: development, experimentation, personal projects.

module "cae_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  # No VNet -- public access, simplest setup
  infrastructure_subnet_id       = null
  internal_load_balancer_enabled = false
  zone_redundancy_enabled        = false

  # Auto-create a Log Analytics workspace
  log_analytics_workspace_id = null
  log_retention_days         = 30

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$0/mo (shared logging)
########################################
# VNet integration for network isolation. Uses an existing
# Log Analytics workspace shared across environments.

module "cae_staging" {
  source = "../"

  name_prefix         = "myapp-staging"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  # VNet integration -- apps run inside your VNet
  infrastructure_subnet_id       = module.vnet.private_subnet_ids[0]
  internal_load_balancer_enabled = false
  zone_redundancy_enabled        = false

  # Share an existing Log Analytics workspace
  log_analytics_workspace_id = azurerm_log_analytics_workspace.shared.id

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$20-80/mo (dedicated logs)
########################################
# VNet integration, internal load balancer (private only),
# zone redundancy for HA, dedicated logging with 90-day retention.

module "cae_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  # VNet integration with internal LB -- apps are private, reachable only from VNet
  infrastructure_subnet_id       = module.vnet.private_subnet_ids[0]
  internal_load_balancer_enabled = true
  zone_redundancy_enabled        = true

  # Dedicated Log Analytics workspace with long retention
  log_analytics_workspace_id = null
  log_retention_days         = 90

  tags = {
    Environment = "production"
  }
}
