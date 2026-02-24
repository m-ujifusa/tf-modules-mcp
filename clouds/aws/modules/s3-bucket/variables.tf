variable "name_prefix" {
  description = "Prefix for the bucket name. Result: '<name_prefix>-<bucket_suffix>'."
  type        = string
}

variable "bucket_suffix" {
  description = "Suffix appended to name_prefix for the bucket name (e.g., 'data', 'artifacts', 'logs')."
  type        = string
  default     = "data"
}

variable "force_destroy" {
  description = "Delete all objects in the bucket when destroying. Use with caution in production."
  type        = bool
  default     = false
}

variable "enable_versioning" {
  description = "Enable S3 object versioning. Required for cross-region replication and MFA delete."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "KMS key ARN for SSE-KMS encryption. If null, AES256 (SSE-S3) is used."
  type        = string
  default     = null
}

variable "block_public_access" {
  description = "Block all public access to the bucket. Set to false only for static website hosting."
  type        = bool
  default     = true
}

variable "lifecycle_rules" {
  description = "Lifecycle rules for transitioning or expiring objects."
  type = list(object({
    id                               = string
    prefix                           = optional(string, null)
    transition_days                  = optional(number, null)
    transition_storage_class         = optional(string, "STANDARD_IA")
    expiration_days                  = optional(number, null)
    noncurrent_version_expiration_days = optional(number, null)
  }))
  default = []
}

variable "cors_rules" {
  description = "CORS rules for browser-based access (e.g., SPA uploads)."
  type = list(object({
    allowed_methods = list(string)
    allowed_origins = list(string)
    allowed_headers = optional(list(string), ["*"])
    expose_headers  = optional(list(string), [])
    max_age_seconds = optional(number, 3000)
  }))
  default = []
}

variable "bucket_policy" {
  description = "JSON bucket policy document. Use aws_iam_policy_document to build."
  type        = string
  default     = null
}

variable "logging_target_bucket" {
  description = "S3 bucket ID to receive server access logs."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
