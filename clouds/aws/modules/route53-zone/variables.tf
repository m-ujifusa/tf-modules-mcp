variable "name_prefix" {
  description = "Prefix applied to resource names (e.g., health checks)."
  type        = string
}

variable "domain_name" {
  description = "DNS domain name for the public hosted zone (e.g., 'example.com')."
  type        = string
}

variable "comment" {
  description = "Optional comment for the public hosted zone."
  type        = string
  default     = null
}

variable "create_public_zone" {
  description = "Create a public hosted zone for the domain."
  type        = bool
  default     = true
}

variable "create_private_zone" {
  description = "Create a private hosted zone associated with specified VPCs."
  type        = bool
  default     = false
}

variable "private_domain_name" {
  description = "Domain name for the private hosted zone. Defaults to var.domain_name if not set."
  type        = string
  default     = null
}

variable "private_vpc_ids" {
  description = "List of VPC IDs to associate with the private hosted zone. First VPC is primary; others are additional associations."
  type        = list(string)
  default     = []
}

variable "health_checks" {
  description = "List of Route53 health checks to create."
  type = list(object({
    name             = string
    fqdn             = string
    port             = number
    type             = string           # HTTP, HTTPS, TCP
    resource_path    = optional(string, "/")
    failure_threshold = optional(number, 3)
    request_interval = optional(number, 30)
  }))
  default = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
