########################################
# Cosmos DB Module -- Example Configurations
########################################
#
# | Configuration                               | Cost/mo     | Use case                                |
# |---------------------------------------------|-------------|-----------------------------------------|
# | Serverless, single region                   | ~$1-5       | Dev, variable workloads                 |
# | 1000 RU/s autoscale, single region          | ~$9         | Small production                        |
# | 5000 RU/s autoscale, zone-redundant         | ~$46        | Production                              |
# | Multi-region active-passive, 1000 RU/s      | ~$17        | Global reads, regional HA               |
# | Multi-region active-active, 1000 RU/s       | ~$33+       | Global writes, low-latency anywhere     |
#

########################################
# Dev -- serverless, single region
########################################

module "cosmos_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  api_kind      = "GlobalDocumentDB"
  capacity_mode = "Serverless"

  consistency_level = "Session"

  geo_locations = [
    {
      location          = "eastus"
      failover_priority = 0
      zone_redundant    = false
    }
  ]

  enable_public_network_access = true
  disable_local_auth           = false  # Allow keys in dev

  ip_range_filter = ["203.0.113.0/24"]  # Office IPs

  database_name = "myapp"
  containers = [
    {
      name                = "users"
      partition_key_paths = ["/userId"]
    },
    {
      name                = "sessions"
      partition_key_paths = ["/sessionId"]
      default_ttl         = 3600  # Sessions expire after 1 hour
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- autoscale, zone-redundant, private endpoint
########################################

module "cosmos_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  api_kind          = "GlobalDocumentDB"
  capacity_mode     = "Provisioned"
  consistency_level = "Session"

  geo_locations = [
    {
      location          = "eastus"
      failover_priority = 0
      zone_redundant    = true  # Zone-redundant primary
    },
    {
      location          = "westus"
      failover_priority = 1
      zone_redundant    = false  # Read replica
    }
  ]

  enable_public_network_access    = false
  disable_local_auth              = true  # RBAC only
  enable_multiple_write_locations = false  # Active-passive

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_cosmos.zone_id

  database_name                     = "myapp"
  database_autoscale_max_throughput = 4000  # Auto-scales 400-4000 RU/s

  containers = [
    {
      name                     = "products"
      partition_key_paths      = ["/categoryId"]
      autoscale_max_throughput = 2000
    },
    {
      name                = "orders"
      partition_key_paths = ["/customerId"]
      # Inherits database-level throughput
      excluded_paths = ["/largePayload/*"]  # Exclude from indexing
    }
  ]

  backup_type               = "Continuous"  # PITR up to 30 days
  backup_storage_redundancy = "Geo"

  log_analytics_workspace_id = module.law.workspace_id

  tags = {
    Environment = "production"
    CostCenter  = "data-789"
  }
}

########################################
# DNS zone for Cosmos DB private endpoint
########################################

module "dns_cosmos" {
  source = "../private-dns-zone"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  zone_name           = "privatelink.documents.azure.com"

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
