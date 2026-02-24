variable "name_prefix" {
  description = "Prefix for the ElastiCache replication group ID. Result: '<name_prefix>-redis'."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for the ElastiCache subnet group. Should be private subnets."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security group IDs to attach to Redis nodes."
  type        = list(string)
}

variable "engine_version" {
  description = "Redis engine version (e.g., '7.1', '7.0', '6.2')."
  type        = string
  default     = "7.1"
}

variable "node_type" {
  description = "ElastiCache node type. E.g., 'cache.t3.micro' (dev), 'cache.r6g.large' (production)."
  type        = string
  default     = "cache.t3.micro"
}

variable "num_cache_nodes" {
  description = "Number of cache nodes (non-cluster mode). 1 = no replication, 2+ = primary + replicas."
  type        = number
  default     = 1
}

variable "cluster_mode_enabled" {
  description = "Enable Redis Cluster Mode (horizontal sharding). Requires num_node_groups and replicas_per_node_group."
  type        = bool
  default     = false
}

variable "num_node_groups" {
  description = "Number of shards in cluster mode (1–500). Only used when cluster_mode_enabled = true."
  type        = number
  default     = 1
}

variable "replicas_per_node_group" {
  description = "Number of replicas per shard in cluster mode. Only used when cluster_mode_enabled = true."
  type        = number
  default     = 1
}

variable "multi_az_enabled" {
  description = "Enable Multi-AZ failover. Requires num_cache_nodes > 1 or cluster mode."
  type        = bool
  default     = false
}

variable "preferred_availability_zones" {
  description = "List of AZs for cache cluster placement. Length must match num_cache_nodes."
  type        = list(string)
  default     = []
}

variable "auth_token" {
  description = "Auth token (password) for Redis AUTH command. Required when transit_encryption is enabled and auth is desired."
  type        = string
  default     = null
  sensitive   = true
}

variable "kms_key_arn" {
  description = "KMS key ARN for at-rest encryption. Defaults to AWS-managed key."
  type        = string
  default     = null
}

variable "parameters" {
  description = "Redis parameter group settings."
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "snapshot_retention_days" {
  description = "Days to retain Redis snapshots (0 = disabled)."
  type        = number
  default     = 1
}

variable "snapshot_window" {
  description = "Daily UTC window for automatic snapshots (e.g., '05:00-06:00')."
  type        = string
  default     = "05:00-06:00"
}

variable "maintenance_window" {
  description = "Weekly UTC window for maintenance (e.g., 'sun:06:00-sun:07:00')."
  type        = string
  default     = "sun:06:00-sun:07:00"
}

variable "apply_immediately" {
  description = "Apply cluster changes immediately instead of during next maintenance window."
  type        = bool
  default     = false
}

variable "auto_minor_version_upgrade" {
  description = "Enable automatic minor version upgrades."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
