########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Key Vault name will be '<name_prefix>-kv'. Must be globally unique and 3-24 chars after suffix."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Key Vault will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Key Vault (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# SKU
########################################

variable "sku_name" {
  description = "SKU tier. 'standard' uses software-protected keys. 'premium' uses HSM-backed keys (required for FIPS 140-2 Level 2 compliance, +$1/key/mo)."
  type        = string
  default     = "standard"

  validation {
    condition     = contains(["standard", "premium"], var.sku_name)
    error_message = "sku_name must be 'standard' or 'premium'."
  }
}

########################################
# Protection Settings
########################################

variable "soft_delete_retention_days" {
  description = "Number of days to retain soft-deleted secrets, keys, and certificates before they can be purged. Minimum 7, maximum 90. Cannot be changed after creation."
  type        = number
  default     = 90

  validation {
    condition     = var.soft_delete_retention_days >= 7 && var.soft_delete_retention_days <= 90
    error_message = "soft_delete_retention_days must be between 7 and 90."
  }
}

variable "enable_purge_protection" {
  description = "Prevent permanent deletion (purge) of a Key Vault and its contents until the retention period expires. Required for compliance workloads. Once enabled, cannot be disabled."
  type        = bool
  default     = true
}

########################################
# Authorization
########################################

variable "enable_rbac_authorization" {
  description = "Use Azure RBAC for data plane authorization instead of vault access policies. Recommended for new deployments. When true, access_policies is ignored — assign roles via azurerm_role_assignment."
  type        = bool
  default     = true
}

variable "access_policies" {
  description = "List of access policies. Only used when enable_rbac_authorization is false. Each entry grants permissions to an Azure AD object."
  type = list(object({
    object_id               = string
    key_permissions         = optional(list(string), [])
    secret_permissions      = optional(list(string), [])
    certificate_permissions = optional(list(string), [])
    storage_permissions     = optional(list(string), [])
  }))
  default = []
}

########################################
# Network Access
########################################

variable "enable_public_network_access" {
  description = "Allow access to the Key Vault from public internet. Set to false when using a private endpoint exclusively. When false, network_acls is ignored."
  type        = bool
  default     = false
}

variable "network_acls_default_action" {
  description = "Default action when no network rule matches. 'Deny' is recommended when using IP rules or subnet restrictions."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Allow", "Deny"], var.network_acls_default_action)
    error_message = "network_acls_default_action must be 'Allow' or 'Deny'."
  }
}

variable "network_acls_bypass" {
  description = "Services that bypass the network ACLs. 'AzureServices' allows trusted Microsoft services. 'None' means strict enforcement."
  type        = list(string)
  default     = ["AzureServices"]
}

variable "network_acls_ip_rules" {
  description = "List of IP addresses or CIDR blocks allowed to access Key Vault when public network access is enabled."
  type        = list(string)
  default     = []
}

variable "network_acls_subnet_ids" {
  description = "List of subnet resource IDs allowed to access Key Vault via service endpoint."
  type        = list(string)
  default     = []
}

########################################
# Private Endpoint
########################################

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the Key Vault private endpoint. When set, a private endpoint is created. Use with enable_public_network_access = false for full private access."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the 'privatelink.vaultcore.azure.net' private DNS zone. When set, the private endpoint is registered in the zone automatically."
  type        = string
  default     = null
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for audit event diagnostics. Recommended for production — captures all key, secret, and certificate operations."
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
