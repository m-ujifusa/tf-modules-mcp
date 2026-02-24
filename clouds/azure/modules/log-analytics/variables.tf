########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Workspace: '<name_prefix>-law', App Insights: '<name_prefix>-appi'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the workspace will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the Log Analytics workspace (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Workspace Configuration
########################################

variable "sku" {
  description = "Pricing tier. 'PerGB2018' is pay-as-you-go and suitable for most environments. Use 'CapacityReservation' for predictable high-volume workloads."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["Free", "PerNode", "Premium", "Standard", "Standalone", "Unlimited", "CapacityReservation", "PerGB2018"], var.sku)
    error_message = "Invalid SKU. Use 'PerGB2018' for most workloads."
  }
}

variable "retention_days" {
  description = "Data retention in days. First 31 days free, $0.10/GB/day after. Max 730 days for interactive retention; data older than this moves to archive tier."
  type        = number
  default     = 30

  validation {
    condition     = var.retention_days >= 30 && var.retention_days <= 730
    error_message = "retention_days must be between 30 and 730."
  }
}

variable "daily_quota_gb" {
  description = "Daily data ingestion cap in GB. -1 means unlimited. Set to protect against unexpected cost spikes in dev/test environments."
  type        = number
  default     = -1
}

########################################
# Application Insights
########################################

variable "enable_application_insights" {
  description = "Create a workspace-based Application Insights component linked to this workspace. Provides APM telemetry for applications."
  type        = bool
  default     = false
}

variable "application_insights_type" {
  description = "Application Insights application type. Affects the default metrics shown in the portal. 'web' for web apps, 'other' for workers/background services."
  type        = string
  default     = "web"

  validation {
    condition     = contains(["web", "other", "java", "MobileCenter", "Node.JS", "phone", "store", "ios"], var.application_insights_type)
    error_message = "Invalid application_insights_type."
  }
}

########################################
# Saved Searches
########################################

variable "saved_searches" {
  description = "List of KQL saved searches to provision in the workspace. Useful for common operational queries."
  type = list(object({
    name         = string
    category     = string
    display_name = string
    query        = string
  }))
  default = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags."
  type        = map(string)
  default     = {}
}
