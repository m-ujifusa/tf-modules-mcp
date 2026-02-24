########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "function_name" {
  description = "Name of the function app. Combined with name_prefix as '{name_prefix}-{function_name}' (e.g., 'myapp-prod-api-handler')."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where resources will be created."
  type        = string
}

variable "location" {
  description = "Azure region for all resources (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# App Service Plan (SKU)
########################################
#
# | SKU     | Type               | vCPU | Memory  | Cost/mo  | Use Case                          |
# |---------|--------------------|------|---------|----------|-----------------------------------|
# | Y1      | Consumption        | Dyn  | Dyn     | Pay/use  | Event-driven, sporadic traffic    |
# | EP1     | Elastic Premium    | 1    | 3.5 GB  | ~$146    | VNet, always-on, pre-warmed       |
# | EP2     | Elastic Premium    | 2    | 7 GB    | ~$292    | Memory-intensive workloads        |
# | EP3     | Elastic Premium    | 4    | 14 GB   | ~$584    | High-compute workloads            |
# | B1      | Basic              | 1    | 1.75 GB | ~$13     | Dev/test                          |
# | S1      | Standard           | 1    | 1.75 GB | ~$73     | Production (non-serverless)       |
# | P1v3    | Premium v3         | 1    | 8 GB    | ~$138    | Production, high performance      |
#
# Consumption (Y1) is the Azure equivalent of AWS Lambda pricing.
# Elastic Premium (EP*) is the closest to Lambda with provisioned concurrency.
#

variable "sku_name" {
  description = "SKU for the App Service Plan. 'Y1' = Consumption (pay-per-use like Lambda), 'EP1'/'EP2'/'EP3' = Elastic Premium (pre-warmed instances), 'B1'/'S1'/'P1v3' = Dedicated."
  type        = string
  default     = "Y1"

  validation {
    condition     = contains(["Y1", "EP1", "EP2", "EP3", "B1", "B2", "B3", "S1", "S2", "S3", "P1v2", "P2v2", "P3v2", "P1v3", "P2v3", "P3v3"], var.sku_name)
    error_message = "Must be a valid App Service Plan SKU: Y1 (Consumption), EP1-EP3 (Elastic Premium), B1-B3, S1-S3, P1v2-P3v2, or P1v3-P3v3."
  }
}

variable "os_type" {
  description = "Operating system for the Function App. 'Linux' (recommended) or 'Windows'."
  type        = string
  default     = "Linux"

  validation {
    condition     = contains(["Linux", "Windows"], var.os_type)
    error_message = "Must be 'Linux' or 'Windows'."
  }
}

########################################
# Runtime Configuration
########################################
#
# Supported stacks and versions (Linux):
#
# | Stack      | runtime_version | Notes                                    |
# |------------|-----------------|------------------------------------------|
# | node       | 20, 18          | LTS versions recommended                 |
# | python     | 3.11, 3.10, 3.9 | Most popular for data/ML functions       |
# | dotnet     | 8, 6            | .NET 8 is LTS                            |
# | java       | 17, 11          | Java 17 is LTS                           |
# | powershell | 7.4, 7.2        | Automation scripts                       |
#

variable "runtime_stack" {
  description = "Runtime stack for the function. Determines the language runtime."
  type        = string

  validation {
    condition     = contains(["node", "python", "dotnet", "java", "powershell"], var.runtime_stack)
    error_message = "Must be one of: node, python, dotnet, java, powershell."
  }
}

variable "runtime_version" {
  description = "Version of the runtime stack. Examples: '20' for Node 20, '3.11' for Python 3.11, '8' for .NET 8, '17' for Java 17, '7.4' for PowerShell."
  type        = string
}

########################################
# Application Settings
########################################

variable "app_settings" {
  description = "Map of application settings (environment variables) for the function app. Equivalent to Lambda environment variables. Sensitive values should use Key Vault references."
  type        = map(string)
  default     = {}
}

########################################
# Storage Account
########################################
#
# Azure Functions require a storage account for storing function code,
# bindings state (triggers, keys), and durable task hubs.
#
# You can either let the module create one or bring your own.
#

variable "storage_account_name" {
  description = "Custom storage account name. Must be globally unique, 3-24 characters, lowercase letters and numbers only. If null, auto-generated from name_prefix."
  type        = string
  default     = null

  validation {
    condition     = var.storage_account_name == null || can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Storage account name must be 3-24 characters, lowercase letters and numbers only."
  }
}

variable "storage_account_tier" {
  description = "Performance tier for the storage account. 'Standard' (HDD) or 'Premium' (SSD). Standard is sufficient for most function apps."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.storage_account_tier)
    error_message = "Must be 'Standard' or 'Premium'."
  }
}

variable "storage_account_replication_type" {
  description = "Replication type for the storage account. 'LRS' (single datacenter), 'ZRS' (zone-redundant), 'GRS' (geo-redundant)."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS"], var.storage_account_replication_type)
    error_message = "Must be one of: LRS, ZRS, GRS, RAGRS."
  }
}

########################################
# Application Insights (Monitoring)
########################################

variable "enable_application_insights" {
  description = "Create an Application Insights instance for function monitoring and telemetry. Equivalent to Lambda + CloudWatch. Cost: ~$2.76/GB ingested, first 5 GB/mo free."
  type        = bool
  default     = true
}

variable "application_insights_type" {
  description = "Type of Application Insights. 'web' for HTTP-triggered functions, 'other' for non-web workloads."
  type        = string
  default     = "web"

  validation {
    condition     = contains(["web", "other", "ios", "java", "phone"], var.application_insights_type)
    error_message = "Must be a valid Application Insights type."
  }
}

variable "application_insights_retention_days" {
  description = "Number of days to retain Application Insights data. Common: 30 (dev), 90 (production), 120/365 (compliance)."
  type        = number
  default     = 90

  validation {
    condition     = contains([30, 60, 90, 120, 180, 270, 365, 550, 730], var.application_insights_retention_days)
    error_message = "Must be a valid retention period: 30, 60, 90, 120, 180, 270, 365, 550, or 730 days."
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for Application Insights. If null, a classic (non-workspace-based) Application Insights is created. Workspace-based is recommended for new deployments."
  type        = string
  default     = null
}

########################################
# Networking
########################################

variable "vnet_integration_subnet_id" {
  description = "Subnet ID for VNet integration (outbound traffic from the function). Equivalent to Lambda VPC config. The subnet must be delegated to 'Microsoft.Web/serverFarms'. Requires Elastic Premium (EP*) or dedicated (S1+) plan -- not available on Consumption (Y1)."
  type        = string
  default     = null
}

variable "https_only" {
  description = "Force all traffic to the function app over HTTPS. Recommended for all environments."
  type        = bool
  default     = true
}

########################################
# Identity
########################################
#
# Managed identities replace connection strings and API keys for
# authenticating to Azure services (Key Vault, Storage, SQL, etc.).
# This is the Azure equivalent of Lambda execution IAM roles.
#

variable "enable_managed_identity" {
  description = "Enable a managed identity for the function app. Used to authenticate to Azure services without storing credentials."
  type        = bool
  default     = true
}

variable "identity_type" {
  description = "Type of managed identity. 'SystemAssigned' (managed by Azure, tied to resource lifecycle) or 'UserAssigned' (independent lifecycle, shareable across resources)."
  type        = string
  default     = "SystemAssigned"

  validation {
    condition     = contains(["SystemAssigned", "UserAssigned"], var.identity_type)
    error_message = "Must be 'SystemAssigned' or 'UserAssigned'."
  }
}

variable "user_assigned_identity_ids" {
  description = "List of user-assigned managed identity IDs to attach to the function app. Only used when identity_type is 'UserAssigned'."
  type        = list(string)
  default     = []
}

########################################
# Feature Toggles
########################################

variable "always_on" {
  description = "Keep the function app always loaded. Reduces cold starts but NOT available on Consumption (Y1) plan. Required for non-HTTP triggered functions on dedicated plans."
  type        = bool
  default     = false
}

variable "function_app_scale_limit" {
  description = "Maximum number of workers the function app can scale out to. 0 = no limit (platform default). Consumption plan default: 200. Elastic Premium: depends on plan."
  type        = number
  default     = 0

  validation {
    condition     = var.function_app_scale_limit >= 0
    error_message = "Must be >= 0."
  }
}

variable "cors_allowed_origins" {
  description = "List of origins allowed for CORS requests. Set to ['*'] to allow all origins (not recommended for production). Leave empty to disable CORS."
  type        = list(string)
  default     = []
}

variable "cors_support_credentials" {
  description = "Whether CORS requests can include credentials (cookies, authorization headers). Only applies when cors_allowed_origins is set."
  type        = bool
  default     = false
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-level default tags."
  type        = map(string)
  default     = {}
}
