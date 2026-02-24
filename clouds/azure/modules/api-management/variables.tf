########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). APIM service: '<name_prefix>-apim'. Must be globally unique."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the APIM service will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the APIM service (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Publisher Info
########################################

variable "publisher_name" {
  description = "Name of your organization or team. Shown in the developer portal and API emails."
  type        = string
}

variable "publisher_email" {
  description = "Contact email for APIM notifications and developer portal registration."
  type        = string
}

########################################
# SKU / Capacity
########################################

variable "sku_name" {
  description = "APIM pricing tier. 'Consumption' = serverless per-call. 'Developer' = dev/test only (no SLA). 'Basic' = 99.9% SLA, no VNet. 'Standard' = 99.9% SLA. 'Premium' = 99.99% SLA, multi-region, VNet injection."
  type        = string
  default     = "Developer"

  validation {
    condition     = contains(["Consumption", "Developer", "Basic", "Standard", "Premium", "Isolated"], var.sku_name)
    error_message = "Invalid sku_name."
  }
}

variable "sku_capacity" {
  description = "Number of APIM units. Consumption tier ignores this (0). Each unit adds capacity and cost."
  type        = number
  default     = 1
}

########################################
# VNet Integration
########################################

variable "virtual_network_type" {
  description = "VNet integration mode. 'None' = no VNet (public). 'External' = APIM accessible from internet, backends in VNet. 'Internal' = APIM only accessible from VNet (Developer/Premium only)."
  type        = string
  default     = "None"

  validation {
    condition     = contains(["None", "External", "Internal"], var.virtual_network_type)
    error_message = "virtual_network_type must be 'None', 'External', or 'Internal'."
  }
}

variable "subnet_id" {
  description = "Subnet ID for VNet injection. Required when virtual_network_type is 'External' or 'Internal'. Must be a /29 or larger dedicated APIM subnet."
  type        = string
  default     = null
}

########################################
# Availability and Network
########################################

variable "zones" {
  description = "Availability zones for zone-redundant deployment. Only supported by Premium tier. E.g., ['1', '2', '3']."
  type        = list(string)
  default     = []
}

variable "enable_public_network_access" {
  description = "Allow access to the APIM gateway from the public internet. Set to false when virtual_network_type = Internal."
  type        = bool
  default     = true
}

variable "enable_http2" {
  description = "Enable HTTP/2 protocol on the APIM gateway."
  type        = bool
  default     = true
}

########################################
# APIs
########################################

variable "apis" {
  description = "List of APIs to deploy into APIM. Use openapi_spec_url to import from an OpenAPI spec."
  type = list(object({
    name                  = string
    display_name          = string
    path                  = string
    revision              = optional(string, "1")
    protocols             = optional(list(string), ["https"])
    service_url           = optional(string, null)
    subscription_required = optional(bool, true)
    openapi_spec_url      = optional(string, null)
  }))
  default = []
}

########################################
# Products
########################################

variable "products" {
  description = "List of API products. Products bundle APIs and apply subscription/approval policies."
  type = list(object({
    product_id            = string
    display_name          = string
    description           = optional(string, "")
    subscription_required = optional(bool, true)
    approval_required     = optional(bool, false)
    published             = optional(bool, true)
    subscriptions_limit   = optional(number, null)
  }))
  default = []
}

########################################
# Named Values
########################################

variable "named_values" {
  description = "List of named values (APIM's key-value store). Use for backend URLs, client IDs, or secret references from Key Vault."
  type = list(object({
    name                = string
    display_name        = string
    value               = optional(string, null)
    secret              = optional(bool, false)
    key_vault_secret_id = optional(string, null)
  }))
  default = []
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for APIM gateway logs and metrics."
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
