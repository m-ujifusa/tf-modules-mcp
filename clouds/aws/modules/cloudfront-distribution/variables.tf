variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "origins" {
  description = "List of origins. Use type='s3' for S3 buckets (OAC is auto-created), or type='custom' for ALB/API GW."
  type = list(object({
    origin_id       = string
    domain_name     = string
    type            = optional(string, "s3")    # "s3" or "custom"
    origin_path     = optional(string, null)
    protocol_policy = optional(string, "https-only")
    http_port       = optional(number, 80)
    https_port      = optional(number, 443)
    custom_headers  = optional(list(object({ name = string, value = string })), [])
  }))
}

variable "default_origin_id" {
  description = "Origin ID used for the default cache behavior."
  type        = string
}

variable "default_root_object" {
  description = "Object returned when root URL is requested (e.g., 'index.html' for SPAs)."
  type        = string
  default     = "index.html"
}

variable "aliases" {
  description = "Custom domain aliases (CNAMEs) for the distribution. Requires certificate_arn."
  type        = list(string)
  default     = []
}

variable "certificate_arn" {
  description = "ACM certificate ARN for custom domains. Must be in us-east-1 for CloudFront."
  type        = string
  default     = null
}

variable "price_class" {
  description = "Price class controls which edge locations serve content. PriceClass_All = global, PriceClass_100 = US/EU only."
  type        = string
  default     = "PriceClass_100"

  validation {
    condition     = contains(["PriceClass_All", "PriceClass_200", "PriceClass_100"], var.price_class)
    error_message = "price_class must be PriceClass_All, PriceClass_200, or PriceClass_100."
  }
}

variable "web_acl_id" {
  description = "ARN of a WAFv2 Web ACL to attach. Must be in us-east-1."
  type        = string
  default     = null
}

variable "default_allowed_methods" {
  description = "HTTP methods forwarded to the origin for the default cache behavior."
  type        = list(string)
  default     = ["GET", "HEAD", "OPTIONS"]
}

variable "default_cache_policy_id" {
  description = "Cache policy ID for the default behavior. AWS managed: CachingOptimized = 658327ea-f89d-4fab-a63d-7e88639e58f6."
  type        = string
  default     = "658327ea-f89d-4fab-a63d-7e88639e58f6"  # CachingOptimized
}

variable "default_origin_request_policy_id" {
  description = "Origin request policy ID. AWS managed: CORS-S3Origin = 88a5eaf4-2fd4-4709-b370-b4c650ea3fcf."
  type        = string
  default     = null
}

variable "default_cloudfront_functions" {
  description = "CloudFront Functions to associate with the default cache behavior."
  type = list(object({
    event_type   = string  # viewer-request or viewer-response
    function_arn = string
  }))
  default = []
}

variable "cache_behaviors" {
  description = "Ordered cache behaviors for specific path patterns."
  type = list(object({
    path_pattern             = string
    origin_id                = string
    allowed_methods          = optional(list(string), ["GET", "HEAD", "OPTIONS"])
    cache_policy_id          = optional(string, null)
    origin_request_policy_id = optional(string, null)
  }))
  default = []
}

variable "custom_error_responses" {
  description = "Custom error pages. Use to support SPA client-side routing (return 200 for 403/404)."
  type = list(object({
    error_code            = number
    response_code         = optional(number, 200)
    response_page_path    = optional(string, "/index.html")
    error_caching_min_ttl = optional(number, 10)
  }))
  default = []
}

variable "geo_restriction_type" {
  description = "Geo restriction type. 'none' = no restriction, 'whitelist' = allow listed, 'blacklist' = deny listed."
  type        = string
  default     = "none"
}

variable "geo_restriction_locations" {
  description = "ISO 3166-1 alpha-2 country codes for geo restriction."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
