########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Server name will be '<name_prefix>-mysql'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the MySQL server will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the MySQL server (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Server Configuration
########################################

variable "mysql_version" {
  description = "MySQL major version. Supported: '5.7', '8.0.21'."
  type        = string
  default     = "8.0.21"

  validation {
    condition     = contains(["5.7", "8.0.21"], var.mysql_version)
    error_message = "mysql_version must be '5.7' or '8.0.21'."
  }
}

variable "sku_name" {
  description = "SKU name in the format '<tier>_<family>_<cores>'. Tiers: B (Burstable), GP (General Purpose), MO (Memory Optimized). Example: 'B_Standard_B1ms', 'GP_Standard_D2ds_v4'."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "storage_size_gb" {
  description = "Storage size in GB. Minimum 20, maximum 16384."
  type        = number
  default     = 20

  validation {
    condition     = var.storage_size_gb >= 20 && var.storage_size_gb <= 16384
    error_message = "storage_size_gb must be between 20 and 16384."
  }
}

variable "iops" {
  description = "Provisioned IOPS for the server. Minimum 396 (free tier). Additional IOPS cost ~$0.10/IOPS/mo."
  type        = number
  default     = 396
}

variable "auto_grow_enabled" {
  description = "Enable automatic storage growth. When enabled, storage scales automatically to prevent server from running out of space."
  type        = bool
  default     = true
}

########################################
# Authentication
########################################

variable "admin_username" {
  description = "Administrator login name. Cannot be 'admin', 'administrator', 'root', 'guest', 'azure_superuser'."
  type        = string
  default     = "mysqladmin"
}

variable "admin_password" {
  description = "Administrator password. Must be 8-128 characters with uppercase, lowercase, digit, and special character."
  type        = string
  sensitive   = true
}

########################################
# Network
########################################

variable "delegated_subnet_id" {
  description = "Subnet ID delegated to 'Microsoft.DBforMySQL/flexibleServers' for VNet injection. When set, the server is not publicly accessible. Requires private_dns_zone_id."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the private DNS zone ('privatelink.mysql.database.azure.com'). Required when delegated_subnet_id is set."
  type        = string
  default     = null
}

variable "firewall_rules" {
  description = "Firewall rules for non-VNet deployments. Use {start_ip='0.0.0.0', end_ip='0.0.0.0'} to allow all Azure services."
  type = list(object({
    name     = string
    start_ip = string
    end_ip   = string
  }))
  default = []
}

########################################
# Backup & HA
########################################

variable "backup_retention_days" {
  description = "Backup retention period in days. Minimum 1, maximum 35."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 35
    error_message = "backup_retention_days must be between 1 and 35."
  }
}

variable "geo_redundant_backup" {
  description = "Enable geo-redundant backup. Adds ~50% to storage cost. Cannot be changed after creation."
  type        = bool
  default     = false
}

variable "ha_mode" {
  description = "High availability mode. 'Disabled' = no HA. 'SameZone' = standby in same zone. 'ZoneRedundant' = standby in different zone. HA doubles compute cost."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Disabled", "SameZone", "ZoneRedundant"], var.ha_mode)
    error_message = "ha_mode must be 'Disabled', 'SameZone', or 'ZoneRedundant'."
  }
}

variable "zone" {
  description = "Preferred availability zone for the primary server (e.g., '1', '2', '3'). Null lets Azure choose."
  type        = string
  default     = null
}

variable "standby_az" {
  description = "Availability zone for the standby server when ha_mode is 'ZoneRedundant'. Should differ from zone."
  type        = string
  default     = null
}

########################################
# Databases
########################################

variable "databases" {
  description = "List of databases to create on the server."
  type = list(object({
    name      = string
    charset   = optional(string, "utf8mb4")
    collation = optional(string, "utf8mb4_unicode_ci")
  }))
  default = []
}

########################################
# Server Configurations
########################################

variable "server_configurations" {
  description = "List of server configuration parameters to set (e.g., max_connections, innodb_buffer_pool_size). See Azure docs for supported parameters."
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
