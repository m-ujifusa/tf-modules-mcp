########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Server name will be '<name_prefix>-psql'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the PostgreSQL server will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the PostgreSQL server (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Server Configuration
########################################

variable "pg_version" {
  description = "PostgreSQL major version. Supported: '13', '14', '15', '16'."
  type        = string
  default     = "16"

  validation {
    condition     = contains(["13", "14", "15", "16"], var.pg_version)
    error_message = "pg_version must be '13', '14', '15', or '16'."
  }
}

variable "sku_name" {
  description = "SKU name in the format '<tier>_<family>_<cores>'. Tiers: B (Burstable), GP (General Purpose), MO (Memory Optimized). Example: 'B_Standard_B1ms', 'GP_Standard_D2s_v3', 'MO_Standard_E4ds_v4'."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "storage_mb" {
  description = "Max storage in MB. Minimum 32768 (32 GB). Billed per GB provisioned."
  type        = number
  default     = 32768

  validation {
    condition     = var.storage_mb >= 32768
    error_message = "storage_mb must be at least 32768 (32 GB)."
  }
}

########################################
# Authentication
########################################

variable "admin_username" {
  description = "Administrator login name. Cannot be 'azure_superuser', 'admin', 'administrator', 'root', 'guest', 'public'."
  type        = string
  default     = "psqladmin"
}

variable "admin_password" {
  description = "Administrator password. Must be at least 8 characters with uppercase, lowercase, digit, and special character."
  type        = string
  sensitive   = true
}

########################################
# Network
########################################

variable "delegated_subnet_id" {
  description = "Subnet ID delegated to 'Microsoft.DBforPostgreSQL/flexibleServers' for VNet injection. When set, the server is not publicly accessible. Requires private_dns_zone_id."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the private DNS zone ('privatelink.postgres.database.azure.com'). Required when delegated_subnet_id is set."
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
  description = "Backup retention period in days. Minimum 7, maximum 35."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_days >= 7 && var.backup_retention_days <= 35
    error_message = "backup_retention_days must be between 7 and 35."
  }
}

variable "geo_redundant_backup" {
  description = "Enable geo-redundant backup. Adds ~50% to storage cost. Cannot be changed after creation."
  type        = bool
  default     = false
}

variable "ha_mode" {
  description = "High availability mode. 'Disabled' = no HA. 'SameZone' = standby in same zone. 'ZoneRedundant' = standby in different zone (recommended for prod). HA doubles compute cost."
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
    charset   = optional(string, "UTF8")
    collation = optional(string, "en_US.utf8")
  }))
  default = []
}

########################################
# Server Configurations
########################################

variable "server_configurations" {
  description = "List of server configuration parameters to set (e.g., max_connections, shared_buffers). See Azure docs for supported parameters."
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
