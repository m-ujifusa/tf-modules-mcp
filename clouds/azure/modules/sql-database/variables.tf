########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). SQL server: '<name_prefix>-sqlsrv', database: '<name_prefix>-db'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the SQL server and database will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the SQL server (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# SQL Server
########################################

variable "sql_version" {
  description = "SQL Server version. '12.0' is the current generation (maps to SQL Server 2022+)."
  type        = string
  default     = "12.0"
}

variable "administrator_login" {
  description = "SQL administrator username. Required even when Entra-only auth is enabled (Azure requires it at creation)."
  type        = string
  default     = "sqladmin"
}

variable "administrator_login_password" {
  description = "SQL administrator password. Sensitive. Store in Key Vault and reference via data source in production. Required even when disable_sql_auth = true."
  type        = string
  sensitive   = true
}

variable "entra_admin_login" {
  description = "Display name of the Azure AD (Entra) administrator user or group."
  type        = string
}

variable "entra_admin_object_id" {
  description = "Object ID of the Azure AD administrator user or group."
  type        = string
}

variable "disable_sql_auth" {
  description = "Disable SQL (username/password) authentication and require Azure AD only. Recommended for production. Requires entra_admin_login and entra_admin_object_id."
  type        = bool
  default     = true
}

variable "enable_public_network_access" {
  description = "Allow connections from public internet. Set to false when using a private endpoint exclusively."
  type        = bool
  default     = false
}

variable "allow_azure_services" {
  description = "Allow trusted Azure services to connect (sets firewall rule 0.0.0.0-0.0.0.0). Only applies when enable_public_network_access is true."
  type        = bool
  default     = false
}

variable "firewall_rules" {
  description = "List of IP firewall rules. Only applies when enable_public_network_access is true."
  type = list(object({
    name     = string
    start_ip = string
    end_ip   = string
  }))
  default = []
}

########################################
# Database
########################################

variable "sku_name" {
  description = "Service tier and compute size. Provisioned: 'GP_Gen5_2' (2 vCores), 'GP_Gen5_4', 'BC_Gen5_2' (Business Critical). Serverless: 'GP_S_Gen5_1', 'GP_S_Gen5_2' (auto-scales, can autopause). DTU-based: 'S0', 'S1', 'P1'."
  type        = string
  default     = "GP_S_Gen5_1"
}

variable "collation" {
  description = "Database collation. Default is standard SQL Latin case-insensitive. Change only if your application requires specific collation behavior."
  type        = string
  default     = "SQL_Latin1_General_CP1_CI_AS"
}

variable "max_size_gb" {
  description = "Maximum database size in GB."
  type        = number
  default     = 32
}

########################################
# Serverless Configuration
########################################
# Only applicable to GP_S_ (General Purpose Serverless) SKUs.

variable "auto_pause_delay_minutes" {
  description = "Minutes of inactivity before the serverless database autopauses. -1 disables autopause. Minimum 60 minutes. Only for GP_S_ SKUs."
  type        = number
  default     = 60

  validation {
    condition     = var.auto_pause_delay_minutes == -1 || var.auto_pause_delay_minutes >= 60
    error_message = "auto_pause_delay_minutes must be -1 (disabled) or >= 60."
  }
}

variable "min_capacity" {
  description = "Minimum vCore count the serverless database scales down to before autopausing. Only for GP_S_ SKUs."
  type        = number
  default     = 0.5
}

########################################
# Backup
########################################

variable "enable_geo_backup" {
  description = "Enable geo-redundant backup storage. Recommended for production. Allows restore to a paired region."
  type        = bool
  default     = true
}

variable "pitr_backup_retention_days" {
  description = "Point-in-time restore retention in days. Range: 1-35. Higher values = more backup storage cost."
  type        = number
  default     = 7

  validation {
    condition     = var.pitr_backup_retention_days >= 1 && var.pitr_backup_retention_days <= 35
    error_message = "pitr_backup_retention_days must be between 1 and 35."
  }
}

variable "pitr_backup_interval_hours" {
  description = "Frequency of PITR backups in hours. 12 or 24."
  type        = number
  default     = 12

  validation {
    condition     = contains([12, 24], var.pitr_backup_interval_hours)
    error_message = "pitr_backup_interval_hours must be 12 or 24."
  }
}

variable "ltr_weekly_retention" {
  description = "Long-term retention weekly backup duration in ISO 8601 format (e.g., 'P1W', 'P4W'). Null disables weekly LTR."
  type        = string
  default     = null
}

variable "ltr_monthly_retention" {
  description = "Long-term retention monthly backup duration (e.g., 'P1M', 'P12M'). Null disables monthly LTR."
  type        = string
  default     = null
}

variable "ltr_yearly_retention" {
  description = "Long-term retention yearly backup duration (e.g., 'P1Y', 'P5Y'). Null disables yearly LTR."
  type        = string
  default     = null
}

variable "ltr_week_of_year" {
  description = "Week of year for yearly LTR backup (1-52). Only used when ltr_yearly_retention is set."
  type        = number
  default     = 1
}

########################################
# Threat Detection (Advanced Threat Protection)
########################################

variable "enable_threat_detection" {
  description = "Enable Advanced Threat Protection to detect anomalous queries and potential SQL injection attempts."
  type        = bool
  default     = false
}

variable "threat_detection_emails" {
  description = "Email addresses to alert when threat detection fires."
  type        = list(string)
  default     = []
}

variable "threat_detection_retention_days" {
  description = "Days to retain threat detection audit logs."
  type        = number
  default     = 30
}

variable "threat_detection_storage_endpoint" {
  description = "Storage account HTTPS endpoint for threat detection logs. Required when enable_threat_detection is true."
  type        = string
  default     = null
}

variable "threat_detection_storage_key" {
  description = "Storage account access key for threat detection logs. Sensitive."
  type        = string
  default     = null
  sensitive   = true
}

########################################
# Private Endpoint
########################################

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the SQL Server private endpoint. When set, creates a private endpoint targeting 'sqlServer'."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the 'privatelink.database.windows.net' private DNS zone."
  type        = string
  default     = null
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for SQL audit and query performance logs."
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
