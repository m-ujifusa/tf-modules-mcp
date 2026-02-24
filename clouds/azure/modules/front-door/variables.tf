########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Profile: '<name_prefix>-afd'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Front Door profile will be created."
  type        = string
}

########################################
# Profile
########################################

variable "sku_name" {
  description = "Front Door SKU. 'Standard_AzureFrontDoor' for basic CDN/routing. 'Premium_AzureFrontDoor' adds WAF, Private Link origins, and bot protection."
  type        = string
  default     = "Standard_AzureFrontDoor"

  validation {
    condition     = contains(["Standard_AzureFrontDoor", "Premium_AzureFrontDoor"], var.sku_name)
    error_message = "sku_name must be 'Standard_AzureFrontDoor' or 'Premium_AzureFrontDoor'."
  }
}

variable "response_timeout_seconds" {
  description = "Maximum response wait time at the origin in seconds. Range: 16-240."
  type        = number
  default     = 60

  validation {
    condition     = var.response_timeout_seconds >= 16 && var.response_timeout_seconds <= 240
    error_message = "response_timeout_seconds must be between 16 and 240."
  }
}

########################################
# Endpoints
########################################

variable "endpoints" {
  description = "List of Front Door endpoints. Each endpoint gets a default hostname '<name>.z01.azurefd.net'."
  type = list(object({
    name    = string
    enabled = optional(bool, true)
  }))
  default = []
}

########################################
# Origin Groups
########################################

variable "origin_groups" {
  description = "List of origin groups for load balancing and health probing."
  type = list(object({
    name                              = string
    session_affinity_enabled          = optional(bool, false)
    lb_sample_size                    = optional(number, 4)
    lb_successful_samples_required    = optional(number, 3)
    lb_additional_latency_ms          = optional(number, 50)
    health_probe_path                 = optional(string, null)
    health_probe_protocol             = optional(string, "Https")
    health_probe_interval_seconds     = optional(number, 100)
  }))
  default = []
}

########################################
# Origins
########################################

variable "origins" {
  description = "List of origins (backend servers). Each origin belongs to an origin group."
  type = list(object({
    name                           = string
    origin_group_name              = string
    host_name                      = string
    origin_host_header             = optional(string, null)
    http_port                      = optional(number, 80)
    https_port                     = optional(number, 443)
    priority                       = optional(number, 1)
    weight                         = optional(number, 1000)
    enabled                        = optional(bool, true)
    certificate_name_check_enabled = optional(bool, true)
  }))
  default = []
}

########################################
# Custom Domains
########################################

variable "custom_domains" {
  description = "List of custom domains to associate with the Front Door profile. Azure manages TLS certificates automatically."
  type = list(object({
    name      = string
    host_name = string
  }))
  default = []
}

########################################
# Routes
########################################

variable "routes" {
  description = "List of routing rules mapping endpoints to origin groups."
  type = list(object({
    name                    = string
    endpoint_name           = string
    origin_group_name       = string
    patterns_to_match       = optional(list(string), ["/*"])
    supported_protocols     = optional(list(string), ["Http", "Https"])
    https_redirect_enabled  = optional(bool, true)
    forwarding_protocol     = optional(string, "HttpsOnly")
    link_to_default_domain  = optional(bool, true)
    custom_domain_names     = optional(list(string), [])
  }))
  default = []
}

########################################
# WAF (Premium only)
########################################

variable "enable_waf" {
  description = "Enable WAF policy with OWASP and bot protection managed rule sets. Only applicable for Premium_AzureFrontDoor SKU."
  type        = bool
  default     = true
}

variable "waf_mode" {
  description = "WAF enforcement mode. 'Prevention' blocks matched requests. 'Detection' logs only."
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Detection", "Prevention"], var.waf_mode)
    error_message = "waf_mode must be 'Detection' or 'Prevention'."
  }
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for access, health probe, and WAF firewall logs."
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
