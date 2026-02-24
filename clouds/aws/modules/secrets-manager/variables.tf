variable "name_prefix" {
  description = "Prefix for the secret name. Full name: '<name_prefix>-<secret_name>'."
  type        = string
}

variable "secret_name" {
  description = "Name suffix for the secret. Combined with name_prefix: '<name_prefix>-<secret_name>'."
  type        = string
  default     = "secret"
}

variable "description" {
  description = "Human-readable description for the secret."
  type        = string
  default     = null
}

variable "kms_key_arn" {
  description = "ARN of the KMS key to encrypt the secret. If null, the default AWS-managed key is used."
  type        = string
  default     = null
}

variable "recovery_window_in_days" {
  description = "Number of days AWS waits before permanently deleting a secret. Use 0 to force immediate deletion (skips recovery window). Otherwise must be 7-30."
  type        = number
  default     = 30

  validation {
    condition     = var.recovery_window_in_days == 0 || (var.recovery_window_in_days >= 7 && var.recovery_window_in_days <= 30)
    error_message = "recovery_window_in_days must be 0 (force delete) or between 7 and 30."
  }
}

variable "secret_value" {
  description = "Initial plaintext value of the secret (string or JSON). If null, no secret version is created. Marked sensitive — not shown in plan output."
  type        = string
  default     = null
  sensitive   = true
}

variable "rotation_lambda_arn" {
  description = "ARN of the Lambda function that rotates the secret. If null, rotation is not configured."
  type        = string
  default     = null
}

variable "rotation_days" {
  description = "Number of days between automatic rotations. Only used when rotation_lambda_arn is set."
  type        = number
  default     = 30
}

variable "secret_policy" {
  description = "JSON resource policy document for cross-account or service access to the secret. If null, no resource policy is applied."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
