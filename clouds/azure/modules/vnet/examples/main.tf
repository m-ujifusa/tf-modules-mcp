########################################
# VNet Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US, fixed costs only):
#
# | Configuration       | NAT GW   | Public IP | Total Fixed | Use Case                                        |
# |---------------------|----------|-----------|-------------|-------------------------------------------------|
# | No NAT              | $0       | $0        | ~$0/mo      | Testing, public-only workloads                  |
# | With NAT            | $32.40   | $3.60     | ~$36/mo     | All environments (zone-redundant by default)    |
#
# Variable costs on top of the above:
#   NAT data processing:   $0.045/GB through the NAT gateway
#   NSG flow log storage:  ~$0.018/GB (Hot tier)
#   Traffic Analytics:     ~$2.76/GB processed
#

########################################
# No NAT -- $0/mo
########################################
# Private subnets have no outbound internet. Use for testing,
# air-gapped workloads, or service endpoint-only access.

module "vnet_no_nat" {
  source = "../"

  name_prefix         = "myapp-test"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  address_space          = ["10.0.0.0/16"]
  public_subnet_prefixes = ["10.0.1.0/24", "10.0.2.0/24"]

  enable_nat_gateway = false
  enable_flow_logs   = false

  tags = {
    Environment = "test"
  }
}

########################################
# Dev/Staging with NAT -- ~$36/mo
########################################
# NAT Gateway for private subnet internet access. Azure NAT is
# zone-redundant by default -- no need for one-per-AZ like AWS.

module "vnet_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  address_space           = ["10.1.0.0/16"]
  public_subnet_prefixes  = ["10.1.1.0/24", "10.1.2.0/24"]
  private_subnet_prefixes = ["10.1.10.0/24", "10.1.11.0/24"]

  enable_nat_gateway = true
  enable_flow_logs   = false

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- ~$36/mo + flow logs
########################################
# Full setup with public/private/database subnets, NAT, and flow logs.

module "vnet_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  address_space            = ["10.2.0.0/16"]
  public_subnet_prefixes   = ["10.2.1.0/24", "10.2.2.0/24"]
  private_subnet_prefixes  = ["10.2.10.0/24", "10.2.11.0/24"]
  database_subnet_prefixes = ["10.2.20.0/24", "10.2.21.0/24"]

  database_service_endpoints = ["Microsoft.Sql", "Microsoft.Storage", "Microsoft.KeyVault"]

  enable_nat_gateway = true

  enable_flow_logs            = true
  network_watcher_name        = "NetworkWatcher_eastus"
  flow_log_storage_account_id = azurerm_storage_account.flow_logs.id
  flow_log_retention_days     = 90

  flow_log_analytics_workspace_id          = azurerm_log_analytics_workspace.example.workspace_id
  flow_log_analytics_workspace_resource_id = azurerm_log_analytics_workspace.example.id
  flow_log_analytics_interval_minutes      = 10

  tags = {
    Environment = "production"
  }
}
