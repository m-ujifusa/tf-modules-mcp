########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Custom topic will be '<name_prefix>-egt', system topic '<name_prefix>-egst'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Event Grid topic will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Event Grid topic (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Topic Configuration
########################################

variable "topic_type" {
  description = "Type of Event Grid topic. 'custom' creates an azurerm_eventgrid_topic for publishing custom events. 'system' creates an azurerm_eventgrid_system_topic for Azure service events (e.g., Storage blob events)."
  type        = string
  default     = "custom"

  validation {
    condition     = contains(["custom", "system"], var.topic_type)
    error_message = "topic_type must be 'custom' or 'system'."
  }
}

variable "input_schema" {
  description = "Event schema for custom topics. 'EventGridSchema' (default), 'CustomEventSchema', or 'CloudEventSchemaV1_0'. Custom topic only."
  type        = string
  default     = "EventGridSchema"

  validation {
    condition     = contains(["EventGridSchema", "CustomEventSchema", "CloudEventSchemaV1_0"], var.input_schema)
    error_message = "input_schema must be 'EventGridSchema', 'CustomEventSchema', or 'CloudEventSchemaV1_0'."
  }
}

variable "source_resource_id" {
  description = "ARM resource ID of the Azure service that generates events (e.g., Storage Account ID). Required for system topics."
  type        = string
  default     = null
}

variable "system_topic_type" {
  description = "Type of Azure service for the system topic (e.g., 'Microsoft.Storage.StorageAccounts', 'Microsoft.KeyVault.vaults', 'Microsoft.ContainerRegistry.Registries'). Required for system topics."
  type        = string
  default     = null
}

variable "inbound_ip_rules" {
  description = "IP rules for restricting custom topic access. When set, only listed IPs can publish events. Enables public_network_access_enabled automatically."
  type = list(object({
    ip_mask = string
    action  = optional(string, "Allow")
  }))
  default = []
}

########################################
# Event Subscriptions
########################################

variable "subscriptions" {
  description = "List of event subscriptions to create. Each subscription routes matching events to an endpoint."
  type = list(object({
    name                 = string
    endpoint_type        = string # "webhook", "storage_queue", "eventhub", "servicebus_queue", "servicebus_topic", "azure_function"
    endpoint_id          = string # Resource ID or URL depending on endpoint_type
    included_event_types = optional(list(string), ["All"])
    subject_begins_with  = optional(string, "")
    subject_ends_with    = optional(string, "")
  }))
  default = []
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for delivery failure logs and metrics. Recommended for production."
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
