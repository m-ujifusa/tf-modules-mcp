########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Account name: '<name_prefix>-cosmos'. Must be globally unique, 3-44 chars, lowercase alphanumeric and hyphens."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Cosmos DB account will be created."
  type        = string
}

variable "location" {
  description = "Primary Azure region for the Cosmos DB account."
  type        = string
}

########################################
# API Kind
########################################

variable "api_kind" {
  description = "Cosmos DB API. 'GlobalDocumentDB' = NoSQL (recommended for new apps). 'MongoDB' = MongoDB wire protocol. 'Parse' = Cassandra. 'Table' = Azure Table Storage compatible."
  type        = string
  default     = "GlobalDocumentDB"

  validation {
    condition     = contains(["GlobalDocumentDB", "MongoDB", "Parse", "Table", "GlobalDocumentDB"], var.api_kind)
    error_message = "api_kind must be one of: GlobalDocumentDB, MongoDB, Parse, Table."
  }
}

########################################
# Consistency
########################################

variable "consistency_level" {
  description = "Consistency model. Strong > BoundedStaleness > Session (default, best for most apps) > ConsistentPrefix > Eventual. Lower consistency = higher throughput and lower latency."
  type        = string
  default     = "Session"

  validation {
    condition     = contains(["Strong", "BoundedStaleness", "Session", "ConsistentPrefix", "Eventual"], var.consistency_level)
    error_message = "Invalid consistency_level."
  }
}

variable "max_interval_in_seconds" {
  description = "BoundedStaleness: max age of stale reads in seconds. Range 5-86400. Only used when consistency_level = BoundedStaleness."
  type        = number
  default     = 5
}

variable "max_staleness_prefix" {
  description = "BoundedStaleness: max number of stale requests tolerated. Range 10-2147483647. Only used when consistency_level = BoundedStaleness."
  type        = number
  default     = 100
}

########################################
# Capacity Mode
########################################

variable "capacity_mode" {
  description = "Throughput capacity mode. 'Provisioned' for predictable workloads (RU/s). 'Serverless' for variable/dev workloads (pay per request, single region only)."
  type        = string
  default     = "Provisioned"

  validation {
    condition     = contains(["Provisioned", "Serverless"], var.capacity_mode)
    error_message = "capacity_mode must be 'Provisioned' or 'Serverless'."
  }
}

variable "total_throughput_limit" {
  description = "Maximum account-level throughput limit in RU/s. -1 means unlimited. Use to cap costs in dev environments."
  type        = number
  default     = -1
}

########################################
# Geo-Replication
########################################

variable "geo_locations" {
  description = "List of geo-locations for the account. Must include at least one (the primary). For multi-region, add additional locations with increasing failover_priority values."
  type = list(object({
    location          = string
    failover_priority = number
    zone_redundant    = optional(bool, false)
  }))
  default = []
}

variable "enable_multiple_write_locations" {
  description = "Enable multi-master writes across all geo-locations. Incompatible with consistency_level = Strong or BoundedStaleness."
  type        = bool
  default     = false
}

########################################
# Network Access
########################################

variable "enable_public_network_access" {
  description = "Allow access from the public internet. Set to false when using a private endpoint exclusively."
  type        = bool
  default     = false
}

variable "virtual_network_rules" {
  description = "List of VNet service endpoint rules for public access restriction."
  type = list(object({
    subnet_id = string
  }))
  default = []
}

variable "ip_range_filter" {
  description = "List of IP addresses or CIDR blocks allowed when public network access is enabled."
  type        = list(string)
  default     = []
}

variable "disable_local_auth" {
  description = "Disable key-based authentication and require Azure AD RBAC. Recommended for production."
  type        = bool
  default     = true
}

########################################
# Database (NoSQL API)
########################################

variable "database_name" {
  description = "Name of the SQL (NoSQL) database to create inside the account."
  type        = string
  default     = "main"
}

variable "database_throughput" {
  description = "Manual throughput in RU/s for the database. Shared across all containers without their own throughput. Minimum 400."
  type        = number
  default     = null
}

variable "database_autoscale_max_throughput" {
  description = "Maximum autoscale throughput in RU/s. Must be a multiple of 1000. When set, database uses autoscale instead of manual throughput."
  type        = number
  default     = null
}

########################################
# Containers (NoSQL API)
########################################

variable "containers" {
  description = "List of NoSQL containers to create within the database."
  type = list(object({
    name                   = string
    partition_key_paths    = list(string)
    default_ttl            = optional(number, -1)  # -1 = disabled
    throughput             = optional(number, null)
    autoscale_max_throughput = optional(number, null)
    included_paths         = optional(list(string), [])
    excluded_paths         = optional(list(string), [])
  }))
  default = []
}

########################################
# Backup
########################################

variable "backup_type" {
  description = "Backup mode. 'Periodic' = automatic periodic backups (default, free). 'Continuous' = PITR up to 30 days (+cost)."
  type        = string
  default     = "Periodic"

  validation {
    condition     = contains(["Continuous", "Periodic"], var.backup_type)
    error_message = "backup_type must be 'Continuous' or 'Periodic'."
  }
}

variable "backup_interval_minutes" {
  description = "Periodic backup interval in minutes. Allowed: 60, 120, 180, 240, 480, 1440. Only for backup_type = Periodic."
  type        = number
  default     = 240
}

variable "backup_retention_hours" {
  description = "Periodic backup retention in hours. Minimum 8, maximum 720 (30 days). Only for backup_type = Periodic."
  type        = number
  default     = 8
}

variable "backup_storage_redundancy" {
  description = "Backup storage redundancy. 'Geo' = geo-redundant (default). 'Zone' = zone-redundant. 'Local' = locally redundant."
  type        = string
  default     = "Geo"

  validation {
    condition     = contains(["Geo", "Zone", "Local"], var.backup_storage_redundancy)
    error_message = "backup_storage_redundancy must be 'Geo', 'Zone', or 'Local'."
  }
}

########################################
# Private Endpoint
########################################

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the Cosmos DB private endpoint targeting the 'Sql' subresource."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the 'privatelink.documents.azure.com' private DNS zone."
  type        = string
  default     = null
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for data plane and query performance logs."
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
