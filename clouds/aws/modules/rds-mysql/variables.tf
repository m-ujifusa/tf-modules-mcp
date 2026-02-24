variable "name_prefix" {
  description = "Prefix for the RDS identifier. Result: '<name_prefix>-mysql'."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for the DB subnet group. Should be private subnets across multiple AZs."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security group IDs to attach to the RDS instance."
  type        = list(string)
}

variable "engine_version" {
  description = "MySQL version (e.g., '8.0.39', '8.4.2')."
  type        = string
  default     = "8.0.39"
}

variable "instance_class" {
  description = "RDS instance type."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Initial storage in GB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum storage for autoscaling in GB."
  type        = number
  default     = 100
}

variable "storage_type" {
  description = "Storage type. 'gp3' provides better baseline IOPS."
  type        = string
  default     = "gp3"
}

variable "kms_key_arn" {
  description = "KMS key ARN for storage encryption. Defaults to AWS-managed key."
  type        = string
  default     = null
}

variable "database_name" {
  description = "Name of the initial database to create."
  type        = string
  default     = "app"
}

variable "master_username" {
  description = "Master database username."
  type        = string
  default     = "dbadmin"
}

variable "master_password" {
  description = "Master database password."
  type        = string
  sensitive   = true
}

variable "multi_az" {
  description = "Enable Multi-AZ deployment for high availability."
  type        = bool
  default     = false
}

variable "parameters" {
  description = "DB parameter group settings."
  type = list(object({
    name         = string
    value        = string
    apply_method = optional(string, "immediate")
  }))
  default = []
}

variable "backup_retention_days" {
  description = "Days to retain automated backups."
  type        = number
  default     = 7
}

variable "backup_window" {
  description = "Preferred UTC backup window."
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Preferred UTC weekly maintenance window."
  type        = string
  default     = "sun:05:00-sun:06:00"
}

variable "delete_automated_backups" {
  description = "Delete automated backups on instance deletion."
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Prevent accidental deletion. Recommended for production."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on deletion."
  type        = bool
  default     = false
}

variable "enhanced_monitoring_interval" {
  description = "Enhanced monitoring interval in seconds (0 = disabled)."
  type        = number
  default     = 60
}

variable "enable_performance_insights" {
  description = "Enable RDS Performance Insights."
  type        = bool
  default     = true
}

variable "performance_insights_retention_days" {
  description = "Retention days for Performance Insights (7 = free tier)."
  type        = number
  default     = 7
}

variable "cloudwatch_logs_exports" {
  description = "Log types to export to CloudWatch. Valid: 'error', 'general', 'slowquery', 'audit'."
  type        = list(string)
  default     = ["error", "slowquery"]
}

variable "auto_minor_version_upgrade" {
  description = "Enable automatic minor version upgrades."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
