########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Namespace will be '<name_prefix>-ehns'. Must be globally unique."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Event Hubs namespace will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Event Hubs namespace (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Namespace Configuration
########################################

variable "sku" {
  description = "Event Hubs namespace SKU. 'Basic' supports 1 consumer group per hub, no Kafka. 'Standard' adds Kafka, multiple consumer groups, capture. 'Premium' adds VNet, private endpoints, dedicated processing units."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be 'Basic', 'Standard', or 'Premium'."
  }
}

variable "throughput_units" {
  description = "Number of throughput units (Standard SKU) or processing units (Premium). Each TU = 1 MB/s in, 2 MB/s out, 1 million events/day."
  type        = number
  default     = 1

  validation {
    condition     = var.throughput_units >= 1 && var.throughput_units <= 40
    error_message = "throughput_units must be between 1 and 40."
  }
}

variable "auto_inflate_enabled" {
  description = "Enable auto-inflate to automatically scale throughput units up to max_throughput_units when load increases. Standard SKU only."
  type        = bool
  default     = false
}

variable "max_throughput_units" {
  description = "Maximum number of throughput units when auto-inflate is enabled. Must be greater than throughput_units. Standard SKU only."
  type        = number
  default     = 20

  validation {
    condition     = var.max_throughput_units >= 1 && var.max_throughput_units <= 40
    error_message = "max_throughput_units must be between 1 and 40."
  }
}

variable "zone_redundant" {
  description = "Enable zone redundancy for the namespace. Replicates data across availability zones. Available for Standard and Premium SKUs in supported regions."
  type        = bool
  default     = false
}

########################################
# Event Hubs
########################################

variable "event_hubs" {
  description = "List of event hubs to create in the namespace. Each hub can have multiple consumer groups."
  type = list(object({
    name              = string
    partition_count   = optional(number, 4)
    message_retention = optional(number, 1) # Days; 1-7 for Standard, 1-90 for Premium
    consumer_groups   = optional(list(string), [])
  }))
  default = []
}

########################################
# Authorization Rules
########################################

variable "authorization_rules" {
  description = "Namespace-level authorization rules for SAS key access. Prefer managed identity access via RBAC (Azure Event Hubs Data Sender/Receiver roles) for new deployments."
  type = list(object({
    name   = string
    listen = optional(bool, true)
    send   = optional(bool, false)
    manage = optional(bool, false)
  }))
  default = []
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for operational logs and metrics. Recommended for production."
  type        = string
  default     = null
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
