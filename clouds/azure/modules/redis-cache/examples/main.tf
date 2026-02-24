########################################
# Redis Cache Module -- Example Configurations
########################################
#
# | Configuration                            | Cost/mo    | Use case                              |
# |------------------------------------------|------------|---------------------------------------|
# | Basic C0 (250 MB)                        | ~$16       | Local dev reference, not production   |
# | Standard C1 (1 GB)                       | ~$110      | Session/token cache, dev/staging      |
# | Standard C2 (6 GB)                       | ~$242      | Application cache, small production   |
# | Premium P1 (6 GB) + private endpoint     | ~$430      | Production, compliance                |
# | Premium P1 + clustering (2 shards)       | ~$844      | High-throughput production            |
#

########################################
# Dev -- Standard C1, public access
########################################

module "redis_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name = "Standard"
  family   = "C"
  capacity = 1

  enable_public_network_access = true
  maxmemory_policy             = "volatile-lru"

  firewall_rules = [
    {
      name     = "office"
      start_ip = "203.0.113.0"
      end_ip   = "203.0.113.255"
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- Premium P1, private endpoint, zone-redundant
########################################

module "redis_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name = "Premium"
  family   = "P"
  capacity = 1

  enable_public_network_access = false
  maxmemory_policy             = "volatile-lru"

  zones = ["1", "2", "3"] # Zone-redundant

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_redis.zone_id

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "eng-123"
  }
}

########################################
# High-throughput -- Premium P1 clustered (3 shards)
########################################

module "redis_cluster" {
  source = "../"

  name_prefix         = "myapp-cache"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name    = "Premium"
  family      = "P"
  capacity    = 1
  shard_count = 3  # 3x the single-shard throughput

  enable_public_network_access = false
  maxmemory_policy             = "allkeys-lru"

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_redis.zone_id

  # RDB persistence every hour for durable caching
  enable_rdb_backup                = true
  rdb_backup_frequency_minutes     = 60
  rdb_max_snapshots                = 2
  rdb_storage_connection_string    = azurerm_storage_account.backups.primary_connection_string

  tags = {
    Environment = "production"
  }
}

########################################
# DNS zone for Redis private endpoint
########################################

module "dns_redis" {
  source = "../private-dns-zone"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  zone_name           = "privatelink.redis.cache.windows.net"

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
