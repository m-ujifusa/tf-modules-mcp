variable "name_prefix" {
  description = "Prefix for ALB and related resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for target groups."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for the ALB. Use public subnets for internet-facing, private for internal."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security group IDs attached to the ALB."
  type        = list(string)
}

variable "internal" {
  description = "Create an internal (private) ALB. Set to false for internet-facing."
  type        = bool
  default     = false
}

variable "idle_timeout" {
  description = "Connection idle timeout in seconds."
  type        = number
  default     = 60
}

variable "enable_deletion_protection" {
  description = "Prevent accidental deletion of the ALB."
  type        = bool
  default     = true
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS listener. If null, HTTP-only listener is created."
  type        = string
  default     = null
}

variable "ssl_policy" {
  description = "SSL negotiation policy for HTTPS listeners."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "access_logs_bucket" {
  description = "S3 bucket name for ALB access logs. If null, access logs are disabled."
  type        = string
  default     = null
}

variable "target_groups" {
  description = "Target groups to create."
  type = list(object({
    name                 = string
    port                 = number
    protocol             = optional(string, "HTTP")
    target_type          = optional(string, "ip")
    deregistration_delay = optional(number, 30)
    health_check_path    = optional(string, "/health")
    healthy_threshold    = optional(number, 3)
    unhealthy_threshold  = optional(number, 3)
    health_check_timeout  = optional(number, 5)
    health_check_interval = optional(number, 30)
    health_check_matcher  = optional(string, "200-299")
    stickiness_enabled   = optional(bool, false)
    stickiness_duration  = optional(number, 86400)
  }))
  default = []
}

variable "default_target_group" {
  description = "Name of the target group to use as the default listener action."
  type        = string
  default     = null
}

variable "listener_rules" {
  description = "Path/host-based routing rules. Each rule forwards to a named target group."
  type = list(object({
    priority     = number
    target_group = string
    path_patterns = optional(list(string), null)
    host_headers  = optional(list(string), null)
  }))
  default = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
