variable "name_prefix" {
  description = "Prefix for the IAM role name. Result: '<name_prefix>-role'."
  type        = string
}

variable "description" {
  description = "Human-readable description of the role's purpose."
  type        = string
  default     = "Managed by Terraform"
}

variable "assume_role_policy" {
  description = <<-EOT
    JSON trust policy document that controls who/what can assume this role.
    Use aws_iam_policy_document data source to build this.

    Common principals:
      - EC2:     { "Service": "ec2.amazonaws.com" }
      - Lambda:  { "Service": "lambda.amazonaws.com" }
      - ECS task: { "Service": "ecs-tasks.amazonaws.com" }
      - EKS IRSA: { "Federated": "<oidc_provider_arn>", Condition: sub = "system:serviceaccount:ns:sa" }
  EOT
  type        = string
}

variable "managed_policy_arns" {
  description = "List of managed IAM policy ARNs to attach. E.g., 'arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess'."
  type        = list(string)
  default     = []
}

variable "inline_policies" {
  description = "List of inline policies to embed in the role. Each needs a unique name and a JSON policy document."
  type = list(object({
    name   = string
    policy = string
  }))
  default = []
}

variable "max_session_duration" {
  description = "Maximum session duration in seconds (1–12 hours). Default: 1 hour."
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration >= 3600 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 3600 and 43200 seconds."
  }
}

variable "path" {
  description = "Path for the IAM role (e.g., '/service-roles/'). Useful for organizing roles."
  type        = string
  default     = "/"
}

variable "create_instance_profile" {
  description = "Create an EC2 instance profile wrapping this role. Required for EC2 and Auto Scaling."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
