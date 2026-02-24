########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to the registry name (e.g., 'myapp-prod'). Hyphens and special characters are automatically stripped -- ACR names must be alphanumeric only."
  type        = string

  validation {
    condition     = length(replace(var.name_prefix, "/[^a-zA-Z0-9]/", "")) >= 5 && length(replace(var.name_prefix, "/[^a-zA-Z0-9]/", "")) <= 50
    error_message = "After removing non-alphanumeric characters, name_prefix must be between 5 and 50 characters."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group where the container registry will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the container registry (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# SKU & Core Configuration
########################################
#
# | SKU      | Cost/mo | Storage | Webhooks | Geo-Replication | Private Link |
# |----------|---------|---------|----------|-----------------|--------------|
# | Basic    | $5      | 10 GB   | 2        | No              | No           |
# | Standard | $20     | 100 GB  | 10       | No              | No           |
# | Premium  | $50     | 500 GB  | 500      | Yes             | Yes          |
#

variable "sku" {
  description = "SKU tier for the container registry. Basic ($5/mo, 10 GB), Standard ($20/mo, 100 GB), or Premium ($50/mo, 500 GB, geo-replication, private link)."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "Must be Basic, Standard, or Premium."
  }
}

variable "admin_enabled" {
  description = "Enable admin user for the registry. Default false -- use managed identity or Azure AD tokens for authentication instead. Admin credentials are shared and not auditable."
  type        = bool
  default     = false
}

########################################
# Network Access
########################################

variable "public_network_access_enabled" {
  description = "Allow access from public networks. Set false to restrict access to private endpoints only (Premium SKU required for private endpoints)."
  type        = bool
  default     = true
}

variable "zone_redundancy_enabled" {
  description = "Enable zone redundancy for the registry. Replicates data across availability zones. Premium SKU only -- ignored for Basic/Standard."
  type        = bool
  default     = false
}

variable "network_rule_set" {
  description = "Network rules to restrict registry access by IP or VNet. Premium SKU only -- ignored for Basic/Standard. Set default_action to 'Deny' and whitelist specific IPs/subnets."
  type = object({
    default_action             = optional(string, "Allow")
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })
  default = null

  validation {
    condition     = var.network_rule_set == null || contains(["Allow", "Deny"], var.network_rule_set.default_action)
    error_message = "default_action must be Allow or Deny."
  }
}

########################################
# Geo-Replication (Premium Only)
########################################

variable "georeplications" {
  description = "List of geo-replication configurations. Premium SKU only -- ignored for Basic/Standard. Each replica adds ~$50/mo. Replicas enable pull from the nearest region."
  type = list(object({
    location                = string
    zone_redundancy_enabled = optional(bool, false)
    tags                    = optional(map(string), {})
  }))
  default = []
}

########################################
# Retention Policy (Premium Only)
########################################

variable "retention_policy_days" {
  description = "Number of days to retain untagged manifests before automatic deletion. Premium SKU only -- ignored for Basic/Standard. Set to 7 for aggressive cleanup or 30 for safety."
  type        = number
  default     = 7

  validation {
    condition     = var.retention_policy_days >= 0 && var.retention_policy_days <= 365
    error_message = "Must be between 0 and 365 days."
  }
}

########################################
# Encryption (Premium Only)
########################################

variable "encryption" {
  description = "Customer-managed key encryption configuration. Premium SKU only -- ignored for Basic/Standard. Requires a Key Vault key and a user-assigned managed identity with Key Vault access."
  type = object({
    key_vault_key_id   = string
    identity_client_id = string
  })
  default = null
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
