########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Used to build names like '<prefix>-cae'."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.name_prefix))
    error_message = "name_prefix must be lowercase alphanumeric with hyphens, and cannot start or end with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group where the Container App Environment will be created."
  type        = string
}

variable "location" {
  description = "Azure region for all resources (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Networking
########################################
#
# VNet integration is optional but recommended for production.
# When infrastructure_subnet_id is provided, the environment runs
# inside your VNet, enabling private endpoints, NSG control, and
# internal load balancers.
#
# Subnet requirements:
#   - Minimum /23 CIDR range (Container Apps needs a large block)
#   - Delegated to Microsoft.App/environments
#   - No other resources in the subnet
#

variable "infrastructure_subnet_id" {
  description = "Subnet ID for VNet integration. Must be a /23 or larger, delegated to 'Microsoft.App/environments'. If null, the environment runs without VNet integration (public only)."
  type        = string
  default     = null
}

variable "internal_load_balancer_enabled" {
  description = "Use an internal load balancer (private IP only). Requires infrastructure_subnet_id. When true, Container Apps are only reachable from within the VNet."
  type        = bool
  default     = false
}

variable "zone_redundancy_enabled" {
  description = "Enable zone redundancy for the environment. Requires VNet integration (infrastructure_subnet_id). Distributes replicas across availability zones for HA."
  type        = bool
  default     = false
}

########################################
# Logging
########################################

variable "log_analytics_workspace_id" {
  description = "ID of an existing Log Analytics workspace for container logs. If null, this module creates a new workspace. Set to an existing workspace ID to share logging across multiple environments."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "Number of days to retain logs in the Log Analytics workspace. Only used when this module creates the workspace (log_analytics_workspace_id is null). Common values: 30 (dev), 60 (staging), 90 (production)."
  type        = number
  default     = 30

  validation {
    condition     = var.log_retention_days >= 30 && var.log_retention_days <= 730
    error_message = "Log retention must be between 30 and 730 days."
  }
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
