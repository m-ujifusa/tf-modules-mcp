variable "name_prefix" {
  description = "Prefix applied to resource names."
  type        = string
}

variable "domain_name" {
  description = "Primary domain name for the certificate (e.g., 'example.com' or '*.example.com')."
  type        = string
}

variable "subject_alternative_names" {
  description = "Additional domain names (SANs) for the certificate. E.g., ['www.example.com', 'api.example.com']."
  type        = list(string)
  default     = []
}

variable "validation_method" {
  description = "Certificate validation method. 'DNS' is recommended (automated via Route 53). 'EMAIL' requires manual action."
  type        = string
  default     = "DNS"

  validation {
    condition     = contains(["DNS", "EMAIL"], var.validation_method)
    error_message = "validation_method must be 'DNS' or 'EMAIL'."
  }
}

variable "route53_zone_id" {
  description = "Route 53 hosted zone ID for automatic DNS validation record creation. If null, validation records must be created manually."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
