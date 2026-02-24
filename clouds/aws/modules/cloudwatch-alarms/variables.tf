variable "name_prefix" {
  description = "Prefix for alarm names."
  type        = string
}

variable "create_sns_topic" {
  description = "Create a dedicated SNS topic for alarm notifications."
  type        = bool
  default     = true
}

variable "alarm_email_addresses" {
  description = "Email addresses to subscribe to the alarm SNS topic."
  type        = list(string)
  default     = []
}

variable "kms_key_id" {
  description = "KMS key for SNS topic encryption."
  type        = string
  default     = null
}

variable "additional_alarm_actions" {
  description = "Additional SNS topic ARNs or Auto Scaling policy ARNs to trigger on ALARM."
  type        = list(string)
  default     = []
}

variable "additional_ok_actions" {
  description = "Additional SNS topic ARNs to notify when alarm returns to OK."
  type        = list(string)
  default     = []
}

variable "metric_alarms" {
  description = <<-EOT
    List of CloudWatch metric alarms to create.

    Common comparison_operator values:
      GreaterThanThreshold, LessThanThreshold,
      GreaterThanOrEqualToThreshold, LessThanOrEqualToThreshold

    Common namespaces: AWS/EC2, AWS/RDS, AWS/Lambda, AWS/ApplicationELB, AWS/ECS
  EOT
  type = list(object({
    alarm_name          = string
    description         = optional(string, null)
    metric_name         = optional(string, null)
    namespace           = optional(string, null)
    comparison_operator = string
    threshold           = number
    evaluation_periods  = optional(number, 2)
    period              = optional(number, 300)
    statistic           = optional(string, "Average")
    unit                = optional(string, null)
    dimensions          = optional(map(string), {})
    treat_missing_data  = optional(string, "missing")
    datapoints_to_alarm = optional(number, null)
    alarm_actions       = optional(list(string), [])
    ok_actions          = optional(list(string), [])
  }))
  default = []
}

variable "composite_alarms" {
  description = "Composite alarms combining multiple metric alarms with AND/OR logic."
  type = list(object({
    alarm_name  = string
    description = optional(string, null)
    alarm_rule  = string  # e.g., "ALARM(myapp-cpu-high) AND ALARM(myapp-memory-high)"
  }))
  default = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
