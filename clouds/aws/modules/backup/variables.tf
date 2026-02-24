variable "name_prefix" {
  description = "Prefix for all resource names. Vault name: '<name_prefix>-backup-vault'."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key to encrypt backup vault contents. If null, the default AWS-managed key is used."
  type        = string
  default     = null
}

variable "backup_rules" {
  description = "List of backup rules defining schedules, retention, and lifecycle for the backup plan."
  type = list(object({
    name                      = string
    schedule                  = string
    start_window_minutes      = optional(number, 60)
    completion_window_minutes = optional(number, 120)
    delete_after_days         = optional(number, 30)
    cold_storage_after_days   = optional(number, null)
  }))
  default = [
    {
      name                      = "daily-backup"
      schedule                  = "cron(0 5 ? * * *)"
      start_window_minutes      = 60
      completion_window_minutes = 120
      delete_after_days         = 30
    }
  ]
}

variable "resource_arns" {
  description = "List of resource ARNs to back up. Supports EC2, EBS, RDS, DynamoDB, EFS, etc. Use alongside or instead of resource_tags."
  type        = list(string)
  default     = []
}

variable "resource_tags" {
  description = "List of tag-based selection conditions. Resources matching any tag are included. Type must be 'STRINGEQUALS', 'STRINGLIKE', or 'STRINGNOTEQUALS'."
  type = list(object({
    type  = string
    key   = string
    value = string
  }))
  default = []
}

variable "vault_lock_min_retention_days" {
  description = "Minimum retention period in days for vault lock (WORM). Once enabled, backups cannot be deleted before this period. Cannot be disabled once set — use with caution."
  type        = number
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
