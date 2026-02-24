########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). App Service Plan will be '<name_prefix>-plan', web app '<name_prefix>-app'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the App Service will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the App Service (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Plan Configuration
########################################

variable "sku_name" {
  description = "App Service Plan SKU. Free: 'F1'. Basic: 'B1','B2','B3'. Standard: 'S1','S2','S3'. Premium: 'P1v3','P2v3','P3v3'. Zone balancing requires Premium (P*) SKU and minimum 3 instances."
  type        = string
  default     = "B1"
}

variable "os_type" {
  description = "Operating system for the App Service Plan. Determines which web app resource is created."
  type        = string
  default     = "Linux"

  validation {
    condition     = contains(["Linux", "Windows"], var.os_type)
    error_message = "os_type must be 'Linux' or 'Windows'."
  }
}

########################################
# App Configuration
########################################

variable "runtime" {
  description = "Application runtime stack. Type is the language (PYTHON, NODE, DOTNETCORE, JAVA, RUBY, PHP for Linux; DOTNET, NODE, PHP, JAVA for Windows). Version is the language version string."
  type = object({
    type    = string
    version = string
  })
  default = {
    type    = "PYTHON"
    version = "3.12"
  }
}

variable "app_settings" {
  description = "Map of application settings (environment variables) to configure on the web app. Sensitive values should be stored in Key Vault and referenced via Key Vault references."
  type        = map(string)
  default     = {}
}

########################################
# Networking
########################################

variable "vnet_integration_subnet_id" {
  description = "Subnet ID for VNet integration (outbound traffic). Requires Standard+ plan. The subnet must be delegated to 'Microsoft.Web/serverFarms'."
  type        = string
  default     = null
}

variable "custom_hostnames" {
  description = "List of custom hostnames to bind to the app (e.g., ['api.example.com']). DNS must be configured before applying."
  type        = list(string)
  default     = []
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for application diagnostic logs (HTTP, console, app logs). Recommended for production."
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
