########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Gateway: '<name_prefix>-agw', public IP: '<name_prefix>-agw-pip'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Application Gateway will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Application Gateway (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# SKU and Capacity
########################################

variable "sku_name" {
  description = "SKU name. 'Standard_v2' for standard load balancing. 'WAF_v2' for Web Application Firewall (recommended for public-facing apps)."
  type        = string
  default     = "WAF_v2"

  validation {
    condition     = contains(["Standard_v2", "WAF_v2"], var.sku_name)
    error_message = "sku_name must be 'Standard_v2' or 'WAF_v2'."
  }
}

variable "sku_tier" {
  description = "SKU tier. Must match sku_name (Standard_v2 → Standard_v2, WAF_v2 → WAF_v2)."
  type        = string
  default     = "WAF_v2"

  validation {
    condition     = contains(["Standard_v2", "WAF_v2"], var.sku_tier)
    error_message = "sku_tier must be 'Standard_v2' or 'WAF_v2'."
  }
}

variable "autoscale_min_capacity" {
  description = "Minimum number of capacity units. Set to 0 for fully autoscaled (will scale to 0 during idle periods). Set to 1+ for minimum guaranteed capacity."
  type        = number
  default     = 0

  validation {
    condition     = var.autoscale_min_capacity >= 0 && var.autoscale_min_capacity <= 100
    error_message = "autoscale_min_capacity must be between 0 and 100."
  }
}

variable "autoscale_max_capacity" {
  description = "Maximum number of capacity units. Each CU handles approximately 2,500 req/s."
  type        = number
  default     = 10

  validation {
    condition     = var.autoscale_max_capacity >= 2 && var.autoscale_max_capacity <= 125
    error_message = "autoscale_max_capacity must be between 2 and 125."
  }
}

variable "zones" {
  description = "Availability zones for the gateway and its public IP. ['1', '2', '3'] for zone-redundant (recommended for production)."
  type        = list(string)
  default     = ["1", "2", "3"]
}

########################################
# Network
########################################

variable "subnet_id" {
  description = "ID of a dedicated subnet for the Application Gateway. Must be at least /26 (64 addresses) and cannot contain other resources. Recommend /24."
  type        = string
}

variable "private_ip_address" {
  description = "Static private IP address for the gateway's private frontend. When set, creates a private frontend listener in addition to the public one. Must be within the gateway subnet range."
  type        = string
  default     = null
}

########################################
# TLS / SSL
########################################

variable "ssl_certificates" {
  description = "List of SSL certificates to load from Azure Key Vault. The gateway's managed identity must have 'Get' permission on the Key Vault secrets."
  type = list(object({
    name                = string
    key_vault_secret_id = string
  }))
  default = []
}

variable "managed_identity_ids" {
  description = "List of user-assigned managed identity resource IDs. The gateway uses this identity to pull TLS certificates from Key Vault."
  type        = list(string)
  default     = []
}

########################################
# Backend Pools
########################################

variable "backend_pools" {
  description = "List of backend address pools. Each pool is a set of IP addresses or FQDNs that the gateway load balances traffic to."
  type = list(object({
    name         = string
    ip_addresses = optional(list(string), [])
    fqdns        = optional(list(string), [])
  }))
  default = []
}

########################################
# Backend HTTP Settings
########################################

variable "backend_http_settings" {
  description = "List of backend HTTP settings controlling how the gateway communicates with backends."
  type = list(object({
    name                  = string
    port                  = number
    protocol              = optional(string, "Http")
    cookie_based_affinity = optional(string, "Disabled")
    request_timeout       = optional(number, 30)
  }))
  default = []
}

########################################
# Listeners
########################################

variable "listeners" {
  description = "List of HTTP listeners defining how the gateway accepts incoming requests."
  type = list(object({
    name                           = string
    frontend_ip_configuration_name = optional(string, "public-frontend")
    frontend_port_name             = optional(string, "port-443")
    protocol                       = optional(string, "Https")
    host_names                     = optional(list(string), [])
    ssl_certificate_name           = optional(string, null)
  }))
  default = []
}

########################################
# Routing Rules
########################################

variable "routing_rules" {
  description = "List of request routing rules mapping listeners to backend pools."
  type = list(object({
    name              = string
    rule_type         = optional(string, "Basic")
    listener_name     = string
    backend_pool_name = string
    http_settings_name = string
    priority          = number
  }))
  default = []
}

########################################
# WAF Configuration
########################################

variable "waf_enabled" {
  description = "Enable the WAF. Only applies when sku_tier = WAF_v2. When false, the WAF policy is in Detection mode only."
  type        = bool
  default     = true
}

variable "waf_mode" {
  description = "WAF mode. 'Prevention' blocks matched requests (production). 'Detection' only logs matched requests (useful during initial deployment)."
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Detection", "Prevention"], var.waf_mode)
    error_message = "waf_mode must be 'Detection' or 'Prevention'."
  }
}

variable "waf_rule_set_version" {
  description = "OWASP rule set version. '3.2' is current. '3.1' for backward compatibility."
  type        = string
  default     = "3.2"
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for access, performance, and WAF firewall logs. Recommended for production."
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
