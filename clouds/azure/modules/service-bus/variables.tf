########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Namespace will be '<name_prefix>-sb'. Must be globally unique."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Service Bus namespace will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Service Bus namespace (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Namespace Configuration
########################################

variable "sku" {
  description = "Service Bus SKU. 'Basic' supports queues only (~$0.10/mo). 'Standard' adds topics/subscriptions (~$10/mo). 'Premium' adds VNet, private endpoints, larger messages, dedicated resources (~$677/mo per messaging unit)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be 'Basic', 'Standard', or 'Premium'."
  }
}

variable "capacity" {
  description = "Number of messaging units for Premium SKU. Supported values: 1, 2, 4, 8, 16. Ignored for Basic/Standard."
  type        = number
  default     = 0

  validation {
    condition     = contains([0, 1, 2, 4, 8, 16], var.capacity)
    error_message = "capacity must be 0 (non-Premium) or 1, 2, 4, 8, 16 (Premium only)."
  }
}

variable "zone_redundant" {
  description = "Enable zone redundancy for the Premium namespace. Distributes replicas across availability zones for higher durability. Premium SKU only."
  type        = bool
  default     = false
}

########################################
# Queues
########################################

variable "queues" {
  description = "List of queues to create in the namespace. Basic SKU supports queues only. Max size 1024-81920 MB depending on SKU."
  type = list(object({
    name                                       = string
    max_size_mb                                = optional(number, 1024)
    default_message_ttl                        = optional(string, "P14D")
    lock_duration                              = optional(string, "PT1M")
    max_delivery_count                         = optional(number, 10)
    enable_dead_lettering_on_message_expiration = optional(bool, true)
    requires_duplicate_detection               = optional(bool, false)
    requires_session                           = optional(bool, false)
  }))
  default = []
}

########################################
# Topics & Subscriptions
########################################

variable "topics" {
  description = "List of topics to create. Topics require Standard or Premium SKU. Each topic can have multiple subscriptions."
  type = list(object({
    name                         = string
    max_size_mb                  = optional(number, 1024)
    default_message_ttl          = optional(string, "P14D")
    requires_duplicate_detection = optional(bool, false)
    subscriptions = optional(list(object({
      name                                 = string
      max_delivery_count                   = optional(number, 10)
      forward_to                           = optional(string, null)
      dead_lettering_on_message_expiration = optional(bool, true)
    })), [])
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
