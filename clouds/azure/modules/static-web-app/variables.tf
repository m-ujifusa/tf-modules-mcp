########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Static Web App will be '<name_prefix>-swa'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Static Web App will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Static Web App. Supported regions for Standard tier may differ from Free — check Azure docs."
  type        = string
}

########################################
# SKU
########################################

variable "sku_tier" {
  description = "Pricing tier. 'Free' ($0/mo) includes 100 GB bandwidth, 2 custom domains, no SLA. 'Standard' (~$9/mo) includes unlimited custom domains, wildcard subdomains, and SLA."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Free", "Standard"], var.sku_tier)
    error_message = "sku_tier must be 'Free' or 'Standard'."
  }
}

########################################
# Custom Domains
########################################

variable "custom_domains" {
  description = "List of custom domains to bind. validation_type can be 'cname-delegation' (CNAME record) or 'dns-txt-token' (TXT record, for apex domains). Standard SKU allows unlimited domains including wildcards."
  type = list(object({
    domain_name     = string
    validation_type = optional(string, "cname-delegation")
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
