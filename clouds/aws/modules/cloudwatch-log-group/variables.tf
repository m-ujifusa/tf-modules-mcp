variable "name_prefix" {
  description = "Prefix for resource policy name."
  type        = string
}

variable "log_group_names" {
  description = "List of log group names to create. Use AWS naming conventions (e.g., '/aws/lambda/myapp-func', '/ecs/myapp-api')."
  type        = list(string)
}

variable "retention_in_days" {
  description = "Log retention in days. 0 = never expire. Common values: 7, 14, 30, 60, 90, 180, 365."
  type        = number
  default     = 30

  validation {
    condition = contains([
      0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653
    ], var.retention_in_days)
    error_message = "retention_in_days must be a valid CloudWatch retention value."
  }
}

variable "kms_key_arn" {
  description = "KMS key ARN for log group encryption. If null, uses CloudWatch default encryption."
  type        = string
  default     = null
}

variable "skip_destroy" {
  description = "Retain log groups when the Terraform resource is destroyed. Useful for audit logs."
  type        = bool
  default     = false
}

variable "metric_filters" {
  description = "Metric filters to extract custom metrics from log data (e.g., error counts, latency)."
  type = list(object({
    name             = string
    log_group_name   = string
    pattern          = string
    metric_name      = string
    metric_namespace = string
    metric_value     = optional(string, "1")
    default_value    = optional(string, null)
    unit             = optional(string, "Count")
  }))
  default = []
}

variable "subscription_filters" {
  description = "Subscription filters to stream logs to Kinesis, Lambda, or another destination."
  type = list(object({
    name           = string
    log_group_name = string
    destination_arn = string
    filter_pattern  = optional(string, "")
    distribution    = optional(string, "ByLogStream")
  }))
  default = []
}

variable "resource_policy" {
  description = "JSON resource policy to allow AWS services (Route53, VPC Flow Logs) to write to log groups."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
