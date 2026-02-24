variable "name_prefix" {
  description = "Prefix for all resource names. Used as the KMS alias: 'alias/<name_prefix>-key'."
  type        = string
}

variable "description" {
  description = "Description of the KMS key."
  type        = string
  default     = "Managed by Terraform"
}

variable "deletion_window_in_days" {
  description = "Number of days before the key is deleted after being scheduled for deletion. Must be between 7 and 30."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30."
  }
}

variable "enable_key_rotation" {
  description = "Enable automatic annual key rotation. Recommended for compliance (SOC2, PCI-DSS)."
  type        = bool
  default     = true
}

variable "multi_region" {
  description = "Create a multi-region primary key. Allows replica keys in other regions. Required for cross-region data replication scenarios."
  type        = bool
  default     = false
}

variable "replica_region" {
  description = "AWS region to create a replica key in. Only used when multi_region=true. Requires a provider alias 'aws.replica' targeting the replica region."
  type        = string
  default     = null
}

variable "key_policy" {
  description = "JSON key policy document. If null, a default policy granting the root account full access is applied."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
