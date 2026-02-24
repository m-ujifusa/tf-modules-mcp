########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where resources will be created."
  type        = string
}

variable "location" {
  description = "Azure region for all resources (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Address Space
########################################

variable "address_space" {
  description = "List of address spaces for the VNet. Use a /16 for large environments, /20-/21 for smaller ones."
  type        = list(string)
  default     = ["10.0.0.0/16"]

  validation {
    condition     = length(var.address_space) >= 1
    error_message = "At least one address space is required."
  }
}

########################################
# Subnets
########################################

variable "public_subnet_prefixes" {
  description = "CIDR prefixes for public subnets. Hosts internet-facing resources like Application Gateways and Azure Bastion."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_prefixes) >= 1
    error_message = "At least one public subnet prefix is required."
  }
}

variable "private_subnet_prefixes" {
  description = "CIDR prefixes for private subnets. Hosts application workloads with outbound internet via NAT Gateway."
  type        = list(string)
  default     = []
}

variable "database_subnet_prefixes" {
  description = "CIDR prefixes for isolated database subnets. No internet access -- for Azure SQL, Cosmos DB, etc. Uses service endpoints."
  type        = list(string)
  default     = []
}

variable "private_subnet_delegations" {
  description = "List of subnet delegations for private subnets. Common delegations: 'Microsoft.ContainerInstance/containerGroups', 'Microsoft.Web/serverFarms' (for App Service VNet integration)."
  type = list(object({
    name         = string
    service_name = string
    actions      = optional(list(string), ["Microsoft.Network/virtualNetworks/subnets/action"])
  }))
  default = []
}

variable "database_service_endpoints" {
  description = "List of service endpoints for database subnets. Common: 'Microsoft.Sql', 'Microsoft.AzureCosmosDB', 'Microsoft.Storage', 'Microsoft.KeyVault'."
  type        = list(string)
  default     = ["Microsoft.Sql", "Microsoft.Storage", "Microsoft.KeyVault"]
}

########################################
# NAT Gateway Configuration
########################################
#
# Unlike AWS (which needs 1 NAT per AZ for HA), Azure NAT Gateway is
# zone-redundant by default with Standard SKU. One NAT Gateway handles
# all private subnets with built-in redundancy.
#
# | enable_nat_gateway | Result               | Cost/mo (fixed) | Use case                         |
# |--------------------|----------------------|-----------------|----------------------------------|
# | false              | No NAT               | $0              | Testing, service endpoint-only   |
# | true               | 1 NAT (zone-redundant)| ~$40            | All environments                 |
#

variable "enable_nat_gateway" {
  description = "Create a NAT Gateway for private subnet outbound internet access. Zone-redundant by default on Azure -- no need for multiple NATs."
  type        = bool
  default     = true
}

variable "nat_idle_timeout_minutes" {
  description = "Idle timeout for NAT Gateway connections in minutes. Default 4, max 120."
  type        = number
  default     = 4

  validation {
    condition     = var.nat_idle_timeout_minutes >= 4 && var.nat_idle_timeout_minutes <= 120
    error_message = "Must be between 4 and 120 minutes."
  }
}

variable "nat_gateway_zones" {
  description = "Availability zones for the NAT Gateway and public IP. Empty list means no zone pinning (zone-redundant). Set to e.g. ['1'] to pin to a specific zone."
  type        = list(string)
  default     = []
}

########################################
# Flow Logs
########################################

variable "enable_flow_logs" {
  description = "Enable NSG flow logs for network traffic monitoring. Requires a storage account and Network Watcher."
  type        = bool
  default     = false
}

variable "network_watcher_name" {
  description = "Name of the Network Watcher instance. Required when enable_flow_logs is true. Azure auto-creates one per region as 'NetworkWatcher_<region>'."
  type        = string
  default     = null
}

variable "network_watcher_resource_group_name" {
  description = "Resource group of the Network Watcher. Defaults to var.resource_group_name if null. Azure auto-created watchers live in 'NetworkWatcherRG'."
  type        = string
  default     = null
}

variable "flow_log_storage_account_id" {
  description = "Storage account ID for NSG flow log storage. Required when enable_flow_logs is true."
  type        = string
  default     = null
}

variable "flow_log_retention_days" {
  description = "Number of days to retain NSG flow logs. Common values: 7 (dev), 30 (staging), 90 (production)."
  type        = number
  default     = 30

  validation {
    condition     = var.flow_log_retention_days >= 1 && var.flow_log_retention_days <= 365
    error_message = "Must be between 1 and 365 days."
  }
}

variable "flow_log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for Traffic Analytics. If null, Traffic Analytics is disabled (flow logs still go to storage)."
  type        = string
  default     = null
}

variable "flow_log_analytics_workspace_resource_id" {
  description = "Full resource ID of the Log Analytics workspace (required when flow_log_analytics_workspace_id is set)."
  type        = string
  default     = null
}

variable "flow_log_analytics_interval_minutes" {
  description = "Traffic Analytics processing interval in minutes. 10 or 60."
  type        = number
  default     = 60

  validation {
    condition     = contains([10, 60], var.flow_log_analytics_interval_minutes)
    error_message = "Must be 10 or 60 minutes."
  }
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
