variable "name_prefix" {
  description = "Prefix for EventBridge resource names."
  type        = string
}

variable "create_event_bus" {
  description = "Create a custom event bus. If false, rules are created on the specified event_bus_name (default: 'default')."
  type        = bool
  default     = false
}

variable "event_bus_name" {
  description = "Name of the event bus to use. 'default' for AWS default bus. Ignored if create_event_bus = true."
  type        = string
  default     = "default"
}

variable "rules" {
  description = "List of EventBridge rules. Each rule needs either event_pattern or schedule_expression."
  type = list(object({
    name                = string
    description         = optional(string, null)
    event_pattern       = optional(string, null)
    schedule_expression = optional(string, null)
    enabled             = optional(bool, true)
  }))
  default = []
}

variable "targets" {
  description = "List of targets for rules. Each target references a rule by name."
  type = list(object({
    rule                         = string
    target_id                    = string
    arn                          = string
    role_arn                     = optional(string, null)
    input                        = optional(string, null)
    input_path                   = optional(string, null)
    message_group_id             = optional(string, null)   # For FIFO SQS
    max_retry_attempts           = optional(number, null)
    maximum_event_age_in_seconds = optional(number, 3600)
    dlq_arn                      = optional(string, null)
  }))
  default = []
}

variable "create_invocation_role" {
  description = "Create an IAM role for EventBridge to invoke targets (needed for SQS, Kinesis, Step Functions)."
  type        = bool
  default     = false
}

variable "invocation_policy" {
  description = "JSON inline policy for the invocation role. Required if create_invocation_role = true."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
