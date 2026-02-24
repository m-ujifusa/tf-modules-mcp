########################################
# ElastiCache Redis Module
########################################
#
# Approximate monthly costs (us-east-1):
#   cache.t3.micro  Single node:     ~$12/mo
#   cache.t3.medium Single node:     ~$49/mo
#   cache.r6g.large Cluster (1+1):   ~$190/mo
#   cache.r6g.large Cluster (3+3):   ~$570/mo
#   Data tiering (r6gd): enables SSD + memory tier
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "elasticache-redis"
  })

  cluster_id = "${var.name_prefix}-redis"
}

########################################
# Subnet Group
########################################

resource "aws_elasticache_subnet_group" "this" {
  name        = "${var.name_prefix}-redis-subnet-group"
  description = "Subnet group for ${local.cluster_id}"
  subnet_ids  = var.subnet_ids

  tags = local.common_tags
}

########################################
# Parameter Group
########################################

resource "aws_elasticache_parameter_group" "this" {
  name        = "${var.name_prefix}-redis${replace(var.engine_version, ".", "")}"
  family      = "redis${split(".", var.engine_version)[0]}"
  description = "Parameter group for ${local.cluster_id}"

  dynamic "parameter" {
    for_each = var.parameters
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  tags = local.common_tags

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# Replication Group (Single or Cluster Mode)
########################################

resource "aws_elasticache_replication_group" "this" {
  replication_group_id = local.cluster_id
  description          = "Redis for ${var.name_prefix}"

  # Engine
  engine               = "redis"
  engine_version       = var.engine_version
  node_type            = var.node_type
  port                 = 6379
  parameter_group_name = aws_elasticache_parameter_group.this.name

  # Topology
  num_cache_clusters         = var.cluster_mode_enabled ? null : var.num_cache_nodes
  num_node_groups            = var.cluster_mode_enabled ? var.num_node_groups : null
  replicas_per_node_group    = var.cluster_mode_enabled ? var.replicas_per_node_group : null
  automatic_failover_enabled = var.num_cache_nodes > 1 || var.cluster_mode_enabled

  # Network
  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = var.security_group_ids

  # Encryption
  at_rest_encryption_enabled  = true
  transit_encryption_enabled  = true
  transit_encryption_mode     = "required"
  auth_token                  = var.auth_token
  kms_key_id                  = var.kms_key_arn

  # Backups
  snapshot_retention_limit = var.snapshot_retention_days
  snapshot_window          = var.snapshot_window
  maintenance_window       = var.maintenance_window

  # Availability
  preferred_cache_cluster_azs = length(var.preferred_availability_zones) > 0 ? var.preferred_availability_zones : null
  multi_az_enabled            = var.multi_az_enabled

  apply_immediately          = var.apply_immediately
  auto_minor_version_upgrade = var.auto_minor_version_upgrade

  tags = merge(local.common_tags, {
    Name = local.cluster_id
  })
}
