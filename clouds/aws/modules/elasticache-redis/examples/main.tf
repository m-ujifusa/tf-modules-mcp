########################################
# ElastiCache Redis -- Example Configurations
########################################
#
# | Configuration                        | Cost/mo   | Use case                    |
# |--------------------------------------|-----------|-----------------------------|
# | cache.t3.micro, single node          | ~$12      | Dev/test, cache             |
# | cache.r6g.large, 1 primary + 1 rep   | ~$190     | Production, session store   |
# | cache.r6g.large, cluster (3 shards)  | ~$570     | High-throughput, large data |
#

########################################
# Dev -- Single node (no replication)
########################################

module "redis_dev" {
  source = "../"

  name_prefix        = "myapp-dev"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_cache.security_group_id]

  node_type       = "cache.t3.micro"
  engine_version  = "7.1"
  num_cache_nodes = 1

  snapshot_retention_days = 0  # No backups for dev

  tags = { Environment = "dev" }
}

########################################
# Production -- Primary + replica, Multi-AZ
########################################

module "redis_prod" {
  source = "../"

  name_prefix        = "myapp-prod"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_cache.security_group_id]

  node_type       = "cache.r6g.large"
  engine_version  = "7.1"
  num_cache_nodes = 2  # Primary + 1 replica
  multi_az_enabled = true

  auth_token = var.redis_auth_token

  snapshot_retention_days = 7

  tags = { Environment = "production" }
}

########################################
# High-throughput -- Cluster mode (3 shards × 1 replica)
########################################

module "redis_cluster" {
  source = "../"

  name_prefix        = "myapp-prod"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_cache.security_group_id]

  node_type      = "cache.r6g.large"
  engine_version = "7.1"

  cluster_mode_enabled    = true
  num_node_groups         = 3
  replicas_per_node_group = 1
  multi_az_enabled        = true

  auth_token = var.redis_auth_token

  snapshot_retention_days = 7

  # Configure max memory policy for cache use case
  parameters = [
    { name = "maxmemory-policy", value = "allkeys-lru" }
  ]

  tags = {
    Environment = "production"
    Tier        = "cache"
  }
}
