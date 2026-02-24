########################################
# General
########################################

variable "name_prefix" {
  description = "Repository name (e.g., 'myapp-api', 'myorg/myapp'). Supports namespaced names with slashes."
  type        = string
}

########################################
# Image Configuration
########################################

variable "image_tag_mutability" {
  description = "Tag mutability setting. IMMUTABLE prevents overwriting tags (recommended for production to ensure deploy reproducibility). MUTABLE allows re-pushing the same tag (convenient for 'latest' in dev)."
  type        = string
  default     = "IMMUTABLE"

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.image_tag_mutability)
    error_message = "Must be MUTABLE or IMMUTABLE."
  }
}

variable "scan_on_push" {
  description = "Enable basic vulnerability scanning when images are pushed. Free and recommended. For enhanced scanning (Inspector), configure separately."
  type        = bool
  default     = true
}

variable "force_delete" {
  description = "Allow deleting the repository even if it contains images. Set true for dev/ephemeral repos. Be careful in production."
  type        = bool
  default     = false
}

########################################
# Encryption
########################################

variable "encryption_type" {
  description = "Encryption type for images at rest. AES256 is free (AWS-managed). KMS allows customer-managed keys (+$1/mo per key)."
  type        = string
  default     = "AES256"

  validation {
    condition     = contains(["AES256", "KMS"], var.encryption_type)
    error_message = "Must be AES256 or KMS."
  }
}

variable "kms_key_arn" {
  description = "ARN of a KMS key for image encryption. Only used when encryption_type is KMS. If null, AWS creates a default KMS key."
  type        = string
  default     = null
}

########################################
# Lifecycle Policy
########################################

variable "lifecycle_policy" {
  description = "Custom lifecycle policy JSON. Overrides the default policy when set. See https://docs.aws.amazon.com/AmazonECR/latest/userguide/lifecycle_policy_examples.html"
  type        = string
  default     = null
}

variable "untagged_image_expiry_days" {
  description = "Days to keep untagged images before auto-deletion. Only used with the default lifecycle policy."
  type        = number
  default     = 1
}

variable "max_tagged_image_count" {
  description = "Maximum number of tagged images to retain. Oldest beyond this count are auto-deleted. Only used with the default lifecycle policy."
  type        = number
  default     = 30
}

variable "lifecycle_tag_prefixes" {
  description = "Tag prefixes to match for the tagged image retention rule. Default matches common tagging patterns (v*, sha-*, latest)."
  type        = list(string)
  default     = ["v", "sha-", "latest", "release-"]
}

########################################
# Repository Policy
########################################

variable "repository_policy" {
  description = "Custom repository policy JSON for access control. Overrides cross_account_pull_arns when set."
  type        = string
  default     = null
}

variable "cross_account_pull_arns" {
  description = "List of AWS account or IAM ARNs granted pull access. Convenience shortcut -- ignored when repository_policy is set."
  type        = list(string)
  default     = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module default tags."
  type        = map(string)
  default     = {}
}
