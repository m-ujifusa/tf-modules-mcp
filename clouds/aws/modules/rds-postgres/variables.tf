variable "name_prefix" {
  description = "Prefix for the RDS identifier (e.g., 'myapp-prod'). Result: '<name_prefix>-postgres'."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for the DB subnet group. Should be private/isolated subnets spanning multiple AZs."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security group IDs to attach to the RDS instance."
  type        = list(string)
}

variable "engine_version" {
  description = "PostgreSQL version (e.g., '16.3', '15.7', '14.12')."
  type        = string
  default     = "16.3"
}

variable "instance_class" {
  description = "RDS instance type. E.g., 'db.t3.micro' (dev), 'db.t3.medium', 'db.r6g.large' (production)."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Initial storage in GB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum storage for auto-scaling in GB. Set to 0 to disable autoscaling."
  type        = number
  default     = 100
}

variable "storage_type" {
  description = "Storage type. 'gp3' is recommended (better baseline IOPS vs gp2 at same cost)."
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
  description = "Master database password. Store in Secrets Manager and reference here."
  type        = string
  sensitive   = true
}

variable "multi_az" {
  description = "Enable Multi-AZ deployment for high availability. Doubles cost but provides automatic failover."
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
  description = "Days to retain automated backups (0 = disabled). Minimum 7 for production."
  type        = number
  default     = 7
}

variable "backup_window" {
  description = "Preferred UTC backup window (e.g., '03:00-04:00')."
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Preferred UTC weekly maintenance window (e.g., 'sun:05:00-sun:06:00')."
  type        = string
  default     = "sun:05:00-sun:06:00"
}

variable "delete_automated_backups" {
  description = "Delete automated backups when the instance is deleted."
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Prevent accidental deletion of the RDS instance. Recommended for production."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on deletion. Set to false for production to preserve last backup."
  type        = bool
  default     = false
}

variable "enhanced_monitoring_interval" {
  description = "Enhanced monitoring interval in seconds (0 = disabled). Valid: 0, 1, 5, 10, 15, 30, 60."
  type        = number
  default     = 60
}

variable "enable_performance_insights" {
  description = "Enable RDS Performance Insights for query analysis."
  type        = bool
  default     = true
}

variable "performance_insights_retention_days" {
  description = "Retention period for Performance Insights data in days. 7 = free, 93–731 = paid."
  type        = number
  default     = 7
}

variable "cloudwatch_logs_exports" {
  description = "Log types to export to CloudWatch. Valid: 'postgresql', 'upgrade'."
  type        = list(string)
  default     = ["postgresql"]
}

variable "auto_minor_version_upgrade" {
  description = "Enable automatic minor version upgrades during maintenance windows."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
