variable "name_prefix" {
  description = "Prefix for all resource names. User pool name: '<name_prefix>-user-pool'."
  type        = string
}

variable "username_attributes" {
  description = "Attributes users can sign in with. 'email' is recommended. Cannot be changed after creation."
  type        = list(string)
  default     = ["email"]
}

variable "password_minimum_length" {
  description = "Minimum length of user passwords."
  type        = number
  default     = 12
}

variable "password_require_uppercase" {
  description = "Require uppercase letters in passwords."
  type        = bool
  default     = true
}

variable "password_require_lowercase" {
  description = "Require lowercase letters in passwords."
  type        = bool
  default     = true
}

variable "password_require_numbers" {
  description = "Require numbers in passwords."
  type        = bool
  default     = true
}

variable "password_require_symbols" {
  description = "Require symbols in passwords."
  type        = bool
  default     = true
}

variable "admin_only_signup" {
  description = "Only allow administrators to create new users. Disables self-registration. Use for internal applications."
  type        = bool
  default     = false
}

variable "mfa_configuration" {
  description = "MFA configuration. 'OFF' disables MFA; 'OPTIONAL' lets users opt in; 'ON' requires MFA for all users."
  type        = string
  default     = "OPTIONAL"

  validation {
    condition     = contains(["OFF", "OPTIONAL", "ON"], var.mfa_configuration)
    error_message = "mfa_configuration must be 'OFF', 'OPTIONAL', or 'ON'."
  }
}

variable "advanced_security_mode" {
  description = "Advanced security features mode. 'ENFORCED' blocks suspicious activity; 'AUDIT' logs only; 'OFF' disables. Incurs additional cost per MAU."
  type        = string
  default     = "ENFORCED"

  validation {
    condition     = contains(["OFF", "AUDIT", "ENFORCED"], var.advanced_security_mode)
    error_message = "advanced_security_mode must be 'OFF', 'AUDIT', or 'ENFORCED'."
  }
}

variable "ses_arn" {
  description = "ARN of the SES verified identity for sending user pool emails. If null, Cognito default email is used (limited to 50 emails/day)."
  type        = string
  default     = null
}

variable "domain" {
  description = "Cognito domain prefix (for Cognito-hosted UI: '<domain>.auth.<region>.amazoncognito.com') or full custom domain. If null, no hosted UI domain is created."
  type        = string
  default     = null
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN for custom domain. Must be in us-east-1. Only used when domain is a custom domain (not a Cognito prefix)."
  type        = string
  default     = null
}

variable "app_clients" {
  description = "List of app clients to create. Each client can have different OAuth flows, scopes, and token validity."
  type = list(object({
    name                       = string
    generate_secret            = optional(bool, false)
    callback_urls              = optional(list(string), [])
    logout_urls                = optional(list(string), [])
    allowed_oauth_flows        = optional(list(string), ["code"])
    allowed_oauth_scopes       = optional(list(string), ["email", "openid", "profile"])
    explicit_auth_flows        = optional(list(string), ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"])
    supported_identity_providers = optional(list(string), ["COGNITO"])
    access_token_validity      = optional(number, 1)
    id_token_validity          = optional(number, 1)
    refresh_token_validity     = optional(number, 30)
  }))
  default = []
}

variable "schema_attributes" {
  description = "Custom schema attributes to add to the user pool. Standard attributes (email, name, etc.) are available by default."
  type = list(object({
    name                = string
    attribute_data_type = string
    required            = optional(bool, false)
    mutable             = optional(bool, true)
  }))
  default = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
