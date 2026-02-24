########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Account name will be '<name_prefix>-<kind>' (e.g., 'myapp-prod-OpenAI')."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the Cognitive Services account will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Cognitive Services account. OpenAI is only available in specific regions (e.g., eastus, westus, swedencentral)."
  type        = string
}

########################################
# Account Configuration
########################################

variable "kind" {
  description = "Cognitive Services kind. Examples: 'OpenAI' (GPT models), 'CognitiveServices' (multi-service), 'TextAnalytics' (language AI), 'ComputerVision', 'SpeechServices', 'FormRecognizer'. See Azure docs for full list."
  type        = string
}

variable "sku_name" {
  description = "SKU name. 'F0' is free tier (limited TPS, not available for all kinds). 'S0' is standard pay-as-you-go. OpenAI requires 'S0'."
  type        = string
  default     = "S0"
}

variable "custom_subdomain_name" {
  description = "Custom subdomain for the account endpoint (e.g., 'myapp-prod-openai' → 'https://myapp-prod-openai.openai.azure.com'). Required for OpenAI and private endpoints. Must be globally unique."
  type        = string
  default     = null
}

########################################
# Security
########################################

variable "public_network_access_enabled" {
  description = "Allow access from public internet. Set to false when using a private endpoint exclusively. When false and no private endpoint is set, the account is inaccessible."
  type        = bool
  default     = false
}

variable "local_auth_enabled" {
  description = "Enable local (API key) authentication. Set to false to enforce Entra ID (managed identity/service principal) auth only. Disable for zero-trust posture."
  type        = bool
  default     = false
}

variable "allowed_ip_ranges" {
  description = "List of IPv4 addresses or CIDR ranges allowed to access the account when public_network_access_enabled is true."
  type        = list(string)
  default     = []
}

variable "allowed_subnet_ids" {
  description = "List of subnet resource IDs allowed to access the account via service endpoint."
  type        = list(string)
  default     = []
}

########################################
# Private Endpoint
########################################

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the private endpoint. When set, a private endpoint targeting the 'account' subresource is created. Use with public_network_access_enabled = false for full private access."
  type        = string
  default     = null
}

########################################
# Customer-Managed Keys
########################################

variable "cmk_key_vault_key_id" {
  description = "Key Vault key ID for customer-managed encryption. When set, data at rest is encrypted with the specified key. Requires the account's system identity to have Key Vault Crypto User role on the key."
  type        = string
  default     = null
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for audit and request/response logs. Recommended for production OpenAI and compliance use cases."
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
