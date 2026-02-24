variable "name_prefix" {
  description = "Prefix for all resource names."
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs to create mount targets in. One mount target is created per subnet. Use private subnets."
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security group IDs to attach to each mount target. Must allow NFS (TCP 2049) inbound from application instances."
  type        = list(string)
}

variable "encrypted" {
  description = "Enable encryption at rest. Strongly recommended for compliance workloads."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN of the KMS key for encryption at rest. If null, the default AWS-managed EFS key is used."
  type        = string
  default     = null
}

variable "performance_mode" {
  description = "EFS performance mode. 'generalPurpose' for most workloads; 'maxIO' for highly parallelized workloads (higher latency)."
  type        = string
  default     = "generalPurpose"

  validation {
    condition     = contains(["generalPurpose", "maxIO"], var.performance_mode)
    error_message = "performance_mode must be 'generalPurpose' or 'maxIO'."
  }
}

variable "throughput_mode" {
  description = "EFS throughput mode. 'bursting' scales with storage; 'provisioned' for workloads needing consistent throughput; 'elastic' for spiky workloads."
  type        = string
  default     = "bursting"

  validation {
    condition     = contains(["bursting", "provisioned", "elastic"], var.throughput_mode)
    error_message = "throughput_mode must be 'bursting', 'provisioned', or 'elastic'."
  }
}

variable "provisioned_throughput_in_mibps" {
  description = "Provisioned throughput in MiB/s. Only used when throughput_mode is 'provisioned'."
  type        = number
  default     = null
}

variable "lifecycle_policies" {
  description = "Lifecycle policies for transitioning files to Infrequent Access (IA) storage. Each object can specify transition_to_ia and/or transition_to_primary."
  type = list(object({
    transition_to_ia      = optional(string, null)
    transition_to_primary = optional(string, null)
  }))
  default = []
}

variable "access_points" {
  description = "EFS access points to create. Each access point enforces a specific root directory, POSIX user, and permissions."
  type = list(object({
    name        = string
    path        = string
    owner_uid   = optional(number, 1000)
    owner_gid   = optional(number, 1000)
    permissions = optional(string, "755")
  }))
  default = []
}

variable "enable_backup" {
  description = "Enable AWS Backup for the EFS file system. Creates daily backups managed by the default backup plan."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
