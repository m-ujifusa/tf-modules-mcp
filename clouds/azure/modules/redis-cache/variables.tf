########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Redis cache will be named '<name_prefix>-redis'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Redis cache will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Redis cache (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# SKU / Capacity
########################################
#
# family + capacity combinations by SKU:
#   Basic/Standard: family=C, capacity=0-6 (0=250MB, 1=1GB, 2=6GB, 3=13GB, 4=26GB, 5=53GB, 6=120GB)
#   Premium:        family=P, capacity=1-5 (1=6GB, 2=13GB, 3=26GB, 4=53GB, 5=120GB)
#

variable "sku_name" {
  description = "Redis cache tier. 'Basic' is single node, no SLA (dev only). 'Standard' is two nodes with ~99.9% SLA. 'Premium' adds clustering, persistence, geo-replication, and VNet support."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku_name)
    error_message = "sku_name must be 'Basic', 'Standard', or 'Premium'."
  }
}

variable "family" {
  description = "Cache family. 'C' for Basic/Standard. 'P' for Premium."
  type        = string
  default     = "C"

  validation {
    condition     = contains(["C", "P"], var.family)
    error_message = "family must be 'C' (Basic/Standard) or 'P' (Premium)."
  }
}

variable "capacity" {
  description = "Cache size. For family=C: 0=250MB, 1=1GB, 2=6GB, 3=13GB, 4=26GB, 5=53GB, 6=120GB. For family=P: 1=6GB, 2=13GB, 3=26GB, 4=53GB, 5=120GB."
  type        = number
  default     = 1
}

########################################
# Network
########################################

variable "enable_public_network_access" {
  description = "Allow access from the public internet. Set to false when using a private endpoint (requires Premium SKU)."
  type        = bool
  default     = false
}

variable "firewall_rules" {
  description = "List of IP firewall rules. Only applies when enable_public_network_access is true."
  type = list(object({
    name     = string
    start_ip = string
    end_ip   = string
  }))
  default = []
}

########################################
# Eviction Policy
########################################

variable "maxmemory_policy" {
  description = "Key eviction policy when memory is full. 'volatile-lru' evicts keys with TTL first (common for caches). 'allkeys-lru' evicts any key. 'noeviction' returns errors (for queues/sessions)."
  type        = string
  default     = "volatile-lru"

  validation {
    condition = contains([
      "noeviction", "allkeys-lru", "volatile-lru", "allkeys-random",
      "volatile-random", "volatile-ttl", "allkeys-lfu", "volatile-lfu"
    ], var.maxmemory_policy)
    error_message = "Invalid maxmemory_policy value."
  }
}

########################################
# Clustering (Premium only)
########################################

variable "shard_count" {
  description = "Number of shards for a clustered Premium cache. 1-10. Increases throughput linearly. Only applicable for Premium SKU."
  type        = number
  default     = 1

  validation {
    condition     = var.shard_count >= 1 && var.shard_count <= 10
    error_message = "shard_count must be between 1 and 10."
  }
}

variable "zones" {
  description = "Availability zones for the Premium cache. E.g., ['1', '2', '3'] for zone-redundant. Only for Premium SKU."
  type        = list(string)
  default     = []
}

########################################
# Persistence (Premium only)
########################################

variable "enable_rdb_backup" {
  description = "Enable RDB (snapshot) persistence. Creates periodic point-in-time snapshots to a storage account. Premium only."
  type        = bool
  default     = false
}

variable "rdb_backup_frequency_minutes" {
  description = "Frequency of RDB snapshots in minutes. Allowed: 15, 30, 60, 360, 720, 1440."
  type        = number
  default     = 60

  validation {
    condition     = contains([15, 30, 60, 360, 720, 1440], var.rdb_backup_frequency_minutes)
    error_message = "rdb_backup_frequency_minutes must be one of: 15, 30, 60, 360, 720, 1440."
  }
}

variable "rdb_max_snapshots" {
  description = "Maximum number of RDB snapshots to retain."
  type        = number
  default     = 1
}

variable "rdb_storage_connection_string" {
  description = "Storage account connection string for RDB backups. Sensitive."
  type        = string
  default     = null
  sensitive   = true
}

variable "enable_aof_backup" {
  description = "Enable AOF (append-only file) persistence for near-real-time durability. Premium only. Higher I/O cost than RDB."
  type        = bool
  default     = false
}

variable "aof_storage_connection_string" {
  description = "Storage account connection string for AOF persistence. Sensitive."
  type        = string
  default     = null
  sensitive   = true
}

########################################
# Private Endpoint (Premium only)
########################################

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the Redis private endpoint. Requires Premium SKU and enable_public_network_access = false."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the 'privatelink.redis.cache.windows.net' private DNS zone."
  type        = string
  default     = null
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for cache metrics and connected client logs."
  type        = string
  default     = null
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags."
  type        = map(string)
  default     = {}
}
