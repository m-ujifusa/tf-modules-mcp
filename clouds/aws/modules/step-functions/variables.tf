variable "name_prefix" {
  description = "Prefix for all resource names. State machine name: '<name_prefix>-<state_machine_name>'."
  type        = string
}

variable "state_machine_name" {
  description = "Name suffix for the state machine. Combined with name_prefix."
  type        = string
  default     = "workflow"
}

variable "definition" {
  description = "Amazon States Language (ASL) JSON definition of the state machine."
  type        = string
}

variable "type" {
  description = "State machine type. STANDARD for long-running (up to 1 year) workflows; EXPRESS for high-volume, short-duration (up to 5 min) workflows."
  type        = string
  default     = "STANDARD"

  validation {
    condition     = contains(["STANDARD", "EXPRESS"], var.type)
    error_message = "type must be 'STANDARD' or 'EXPRESS'."
  }
}

variable "enable_tracing" {
  description = "Enable AWS X-Ray tracing for the state machine."
  type        = bool
  default     = true
}

variable "create_log_group" {
  description = "Create a CloudWatch log group for the state machine. If false, supply log_group_arn to use an existing group."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Number of days to retain state machine execution logs. Only used when create_log_group=true."
  type        = number
  default     = 30
}

variable "log_group_arn" {
  description = "ARN of an existing CloudWatch log group. If null and create_log_group=true, a new group is created automatically."
  type        = string
  default     = null
}

variable "execution_policy" {
  description = "JSON IAM policy document for the state machine execution role. Grants permissions to invoke Lambda, DynamoDB, SQS, etc. If null, a minimal CloudWatch Logs + X-Ray policy is applied."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
