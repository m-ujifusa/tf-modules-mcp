variable "name_prefix" {
  description = "Prefix for API Gateway resource names."
  type        = string
}

variable "description" {
  description = "Description of the HTTP API."
  type        = string
  default     = "Managed by Terraform"
}

variable "stage_name" {
  description = "Stage name. Use '$default' for a default stage with no path prefix."
  type        = string
  default     = "$default"
}

variable "auto_deploy" {
  description = "Automatically deploy changes to the stage. Recommended for HTTP APIs."
  type        = bool
  default     = true
}

variable "cors" {
  description = "CORS configuration for browser-based clients. Set allow_origins to specific domains in production."
  type = object({
    allow_origins     = list(string)
    allow_methods     = optional(list(string), ["GET", "POST", "PUT", "DELETE", "OPTIONS"])
    allow_headers     = optional(list(string), ["Content-Type", "Authorization"])
    expose_headers    = optional(list(string), [])
    allow_credentials = optional(bool, false)
    max_age           = optional(number, 300)
  })
  default = null
}

variable "throttling_burst_limit" {
  description = "Burst limit for default route throttling."
  type        = number
  default     = 5000
}

variable "throttling_rate_limit" {
  description = "Rate limit (req/s) for default route throttling."
  type        = number
  default     = 10000
}

variable "enable_detailed_metrics" {
  description = "Enable per-route CloudWatch metrics."
  type        = bool
  default     = false
}

variable "access_log_destination_arn" {
  description = "CloudWatch log group ARN for access logging."
  type        = string
  default     = null
}

variable "jwt_authorizers" {
  description = "JWT authorizers for route-level auth. Supports Cognito, Auth0, Okta, etc."
  type = list(object({
    name     = string
    issuer   = string
    audience = list(string)
  }))
  default = []
}

variable "integrations" {
  description = "Backend integrations (Lambda ARN, ALB listener ARN, HTTP URL)."
  type = list(object({
    id                     = string
    uri                    = string
    type                   = optional(string, "AWS_PROXY")
    method                 = optional(string, "POST")
    payload_format_version = optional(string, "2.0")
  }))
  default = []
}

variable "routes" {
  description = "Routes mapped to integrations. E.g., method='GET', path='/users'."
  type = list(object({
    method         = string
    path           = string
    integration_id = string
    authorizer     = optional(string, null)
  }))
  default = []
}

variable "domain_name" {
  description = "Custom domain name (e.g., 'api.example.com')."
  type        = string
  default     = null
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the custom domain."
  type        = string
  default     = null
}

variable "base_path" {
  description = "Base path for the API mapping on the custom domain."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
