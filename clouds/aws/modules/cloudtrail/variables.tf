variable "name_prefix" {
  description = "Prefix for all resource names. Trail name: '<name_prefix>-trail'."
  type        = string
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket to deliver CloudTrail logs to. The bucket must have an appropriate bucket policy allowing CloudTrail to write."
  type        = string
}

variable "s3_key_prefix" {
  description = "Key prefix for CloudTrail log files in the S3 bucket. If null, name_prefix is used as the prefix."
  type        = string
  default     = null
}

variable "multi_region" {
  description = "Enable multi-region trail. Captures events from all AWS regions. Recommended for security and compliance."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN of the KMS key to encrypt log files. If null, log files are not encrypted with a CMK."
  type        = string
  default     = null
}

variable "log_group_arn" {
  description = "ARN of the CloudWatch log group to deliver CloudTrail events to. If null, CloudWatch integration is disabled. An IAM role is created automatically when this is set."
  type        = string
  default     = null
}

variable "enable_insight" {
  description = "Enable CloudTrail Insights to detect unusual API call rates. Incurs additional cost."
  type        = bool
  default     = false
}

variable "event_selectors" {
  description = "List of event selectors to filter which events are logged. If empty, all management events are logged."
  type = list(object({
    read_write_type           = optional(string, "All")
    include_management_events = optional(bool, true)
    data_resources = optional(list(object({
      type   = string
      values = list(string)
    })), [])
  }))
  default = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
