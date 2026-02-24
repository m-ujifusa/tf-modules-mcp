variable "name_prefix" {
  description = "Prefix for all resource names. WAF ACL name: '<name_prefix>-waf'."
  type        = string
}

variable "scope" {
  description = "Scope of the Web ACL. 'REGIONAL' for ALB/API Gateway; 'CLOUDFRONT' for CloudFront distributions (must be deployed in us-east-1)."
  type        = string
  default     = "REGIONAL"

  validation {
    condition     = contains(["REGIONAL", "CLOUDFRONT"], var.scope)
    error_message = "scope must be 'REGIONAL' or 'CLOUDFRONT'."
  }
}

variable "default_action" {
  description = "Default action for requests not matching any rule. 'allow' passes traffic; 'block' returns a 403."
  type        = string
  default     = "allow"

  validation {
    condition     = contains(["allow", "block"], var.default_action)
    error_message = "default_action must be 'allow' or 'block'."
  }
}

variable "managed_rule_groups" {
  description = "List of AWS or third-party managed rule groups to add. Priority must be unique across all rules."
  type = list(object({
    name            = string
    vendor_name     = optional(string, "AWS")
    priority        = number
    override_action = optional(string, "none")
  }))
  default = [
    {
      name            = "AWSManagedRulesCommonRuleSet"
      vendor_name     = "AWS"
      priority        = 10
      override_action = "none"
    },
    {
      name            = "AWSManagedRulesKnownBadInputsRuleSet"
      vendor_name     = "AWS"
      priority        = 20
      override_action = "none"
    }
  ]
}

variable "ip_sets" {
  description = "List of IP sets to create. Reference by name in ip_set_rules."
  type = list(object({
    name               = string
    addresses          = list(string)
    ip_address_version = optional(string, "IPV4")
  }))
  default = []
}

variable "ip_set_rules" {
  description = "List of rules that reference IP sets. Use to allow or block specific CIDR ranges. Priority must be unique across all rules."
  type = list(object({
    name        = string
    priority    = number
    ip_set_name = string
    action      = optional(string, "block")
  }))
  default = []
}

variable "resource_arns" {
  description = "List of ALB ARNs to associate the WAF with. Only used when scope='REGIONAL'. CloudFront associations are managed in the CloudFront distribution resource."
  type        = list(string)
  default     = []
}

variable "log_destination_arn" {
  description = "ARN of the log destination (Kinesis Firehose, S3, or CloudWatch log group). Must start with 'aws-waf-logs-'. If null, logging is disabled."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
