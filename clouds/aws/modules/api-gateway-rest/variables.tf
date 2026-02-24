variable "name_prefix" {
  description = "Prefix for API Gateway resource names."
  type        = string
}

variable "description" {
  description = "Description of the REST API."
  type        = string
  default     = "Managed by Terraform"
}

variable "endpoint_type" {
  description = "API endpoint type. REGIONAL for same-region, EDGE for CloudFront-fronted, PRIVATE for VPC-only."
  type        = string
  default     = "REGIONAL"

  validation {
    condition     = contains(["REGIONAL", "EDGE", "PRIVATE"], var.endpoint_type)
    error_message = "endpoint_type must be REGIONAL, EDGE, or PRIVATE."
  }
}

variable "stage_name" {
  description = "Deployment stage name (e.g., 'v1', 'prod', 'dev')."
  type        = string
  default     = "v1"
}

variable "redeployment_trigger" {
  description = "Change this value to force a new deployment (e.g., sha1 of API definition)."
  type        = string
  default     = "initial"
}

variable "cache_cluster_size" {
  description = "Response cache size in GB. Null = disabled. Valid: 0.5, 1.6, 6.1, 13.5, 28.4, 58.2, 118, 237."
  type        = string
  default     = null
}

variable "access_log_destination_arn" {
  description = "ARN of a CloudWatch log group or Kinesis Firehose for access logs."
  type        = string
  default     = null
}

variable "enable_xray_tracing" {
  description = "Enable AWS X-Ray tracing for the stage."
  type        = bool
  default     = true
}

variable "logging_level" {
  description = "Execution log level. OFF = no logs, ERROR = errors only, INFO = full request/response."
  type        = string
  default     = "ERROR"

  validation {
    condition     = contains(["OFF", "ERROR", "INFO"], var.logging_level)
    error_message = "logging_level must be OFF, ERROR, or INFO."
  }
}

variable "throttling_burst_limit" {
  description = "Stage-level throttling burst limit (concurrent requests). -1 = disabled."
  type        = number
  default     = 5000
}

variable "throttling_rate_limit" {
  description = "Stage-level throttling rate limit (requests/second). -1 = disabled."
  type        = number
  default     = 10000
}

variable "authorizers" {
  description = "Lambda or Cognito authorizers for API methods."
  type = list(object({
    name           = string
    type           = optional(string, "TOKEN")
    authorizer_uri = optional(string, null)
    identity_source = optional(string, "method.request.header.Authorization")
    ttl_seconds    = optional(number, 300)
  }))
  default = []
}

variable "usage_plans" {
  description = "Usage plans for API key-based throttling and quotas."
  type = list(object({
    name         = string
    burst_limit  = optional(number, null)
    rate_limit   = optional(number, null)
    quota_limit  = optional(number, null)
    quota_period = optional(string, "MONTH")
  }))
  default = []
}

variable "domain_name" {
  description = "Custom domain name for the API (e.g., 'api.example.com'). Requires certificate_arn."
  type        = string
  default     = null
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the custom domain. Must be in the same region."
  type        = string
  default     = null
}

variable "base_path" {
  description = "Base path mapping for the custom domain (e.g., 'v1'). Empty string = root."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
