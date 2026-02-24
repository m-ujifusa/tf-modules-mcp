########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix for the storage account name. Hyphens are stripped and the suffix 'sa' is appended. Result must be 3-24 lowercase alphanumeric characters and globally unique."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the storage account will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the storage account (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Account Configuration
########################################

variable "account_kind" {
  description = "Kind of storage account. 'StorageV2' is the default and recommended for most use cases. 'BlobStorage' for blob-only. 'FileStorage' for Azure Files Premium."
  type        = string
  default     = "StorageV2"

  validation {
    condition     = contains(["BlobStorage", "BlockBlobStorage", "FileStorage", "Storage", "StorageV2"], var.account_kind)
    error_message = "account_kind must be one of: BlobStorage, BlockBlobStorage, FileStorage, Storage, StorageV2."
  }
}

variable "account_tier" {
  description = "Performance tier. 'Standard' uses magnetic drives (sufficient for most workloads). 'Premium' uses SSDs (for low-latency, high-throughput scenarios)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "account_tier must be 'Standard' or 'Premium'."
  }
}

variable "replication_type" {
  description = "Data replication strategy. LRS=3 copies in one datacenter. ZRS=3 AZs in one region. GRS=LRS + async copy to paired region. RAGRS=GRS + read access to secondary. GZRS=ZRS + GRS."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.replication_type)
    error_message = "replication_type must be one of: LRS, ZRS, GRS, RAGRS, GZRS, RAGZRS."
  }
}

variable "access_tier" {
  description = "Default access tier for blob storage. 'Hot' for frequently accessed data. 'Cool' for infrequent access (30-day minimum, lower storage cost, higher retrieval cost)."
  type        = string
  default     = "Hot"

  validation {
    condition     = contains(["Hot", "Cool"], var.access_tier)
    error_message = "access_tier must be 'Hot' or 'Cool'."
  }
}

########################################
# Security
########################################

variable "enable_public_network_access" {
  description = "Allow access from the public internet. Set to false when using a private endpoint exclusively. When false, network rules are ignored."
  type        = bool
  default     = false
}

variable "enable_shared_access_key" {
  description = "Allow access via storage account keys (SAS tokens). When false, only Azure AD (OAuth) authentication is permitted. Disable for compliance workloads."
  type        = bool
  default     = false
}

variable "network_default_action" {
  description = "Default network access action when public access is enabled. 'Deny' with explicit allow rules is recommended."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Allow", "Deny"], var.network_default_action)
    error_message = "network_default_action must be 'Allow' or 'Deny'."
  }
}

variable "network_bypass" {
  description = "Azure services that bypass the network ACLs. 'AzureServices' allows trusted Microsoft services (e.g., Azure Backup, Azure Monitor)."
  type        = list(string)
  default     = ["AzureServices"]
}

variable "network_ip_rules" {
  description = "List of public IP addresses or CIDR blocks allowed when public access is enabled."
  type        = list(string)
  default     = []
}

variable "network_subnet_ids" {
  description = "List of subnet resource IDs allowed via service endpoints when public access is enabled."
  type        = list(string)
  default     = []
}

########################################
# Blob Properties
########################################

variable "enable_blob_versioning" {
  description = "Enable blob versioning to automatically maintain previous versions on overwrite or delete. Increases storage costs."
  type        = bool
  default     = false
}

variable "blob_soft_delete_days" {
  description = "Soft delete retention for blobs in days. 0 disables soft delete. Recommended minimum: 7 days for production."
  type        = number
  default     = 7

  validation {
    condition     = var.blob_soft_delete_days >= 0 && var.blob_soft_delete_days <= 365
    error_message = "blob_soft_delete_days must be between 0 and 365."
  }
}

variable "container_soft_delete_days" {
  description = "Soft delete retention for containers in days. 0 disables container-level soft delete."
  type        = number
  default     = 7

  validation {
    condition     = var.container_soft_delete_days >= 0 && var.container_soft_delete_days <= 365
    error_message = "container_soft_delete_days must be between 0 and 365."
  }
}

variable "blob_cors_rules" {
  description = "List of CORS rules for the Blob service. Required when accessing blobs directly from a browser."
  type = list(object({
    allowed_headers    = list(string)
    allowed_methods    = list(string)
    allowed_origins    = list(string)
    exposed_headers    = list(string)
    max_age_in_seconds = number
  }))
  default = []
}

########################################
# Containers
########################################

variable "containers" {
  description = "List of blob containers to create. access_type: 'private' (default), 'blob' (public blob read), 'container' (public container+blob read, avoid in production)."
  type = list(object({
    name        = string
    access_type = optional(string, "private")
  }))
  default = []
}

########################################
# Lifecycle Management
########################################

variable "lifecycle_rules" {
  description = "Blob lifecycle management rules for automated tiering and deletion."
  type = list(object({
    name                        = string
    prefix_match                = optional(list(string), [])
    blob_types                  = optional(list(string), ["blockBlob"])
    tier_to_cool_after_days     = optional(number)
    tier_to_cold_after_days     = optional(number)
    tier_to_archive_after_days  = optional(number)
    delete_after_days           = optional(number)
  }))
  default = []
}

########################################
# Private Endpoint
########################################

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the Blob storage private endpoint. When set, a private endpoint targeting the 'blob' subresource is created."
  type        = string
  default     = null
}

variable "private_dns_zone_id" {
  description = "Resource ID of the 'privatelink.blob.core.windows.net' private DNS zone. When set, registers the private endpoint IP in the zone."
  type        = string
  default     = null
}

########################################
# Diagnostics
########################################

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID for storage diagnostics (read/write/delete operations). Recommended for production."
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
