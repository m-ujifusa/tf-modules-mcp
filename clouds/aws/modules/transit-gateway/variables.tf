variable "name_prefix" {
  description = "Prefix for all Transit Gateway resource names."
  type        = string
}

variable "description" {
  description = "Description of the Transit Gateway."
  type        = string
  default     = null
}

variable "amazon_side_asn" {
  description = "Private Autonomous System Number (ASN) for the Amazon side of a BGP session. Range: 64512–65534 or 4200000000–4294967294."
  type        = number
  default     = 64512
}

variable "auto_accept_shared_attachments" {
  description = "Automatically accept cross-account attachment requests. Set to false for manual approval."
  type        = bool
  default     = false
}

variable "default_route_table_association" {
  description = "Associate attachments with the default route table automatically."
  type        = bool
  default     = true
}

variable "default_route_table_propagation" {
  description = "Propagate attachment routes to the default route table automatically."
  type        = bool
  default     = true
}

variable "enable_multicast" {
  description = "Enable multicast support on the Transit Gateway."
  type        = bool
  default     = false
}

variable "vpc_attachments" {
  description = "VPC attachments to create. Subnets should be in each AZ you want TGW to use (typically one per AZ)."
  type = list(object({
    name                        = string
    vpc_id                      = string
    subnet_ids                  = list(string)
    associate_default_route_table = optional(bool, true)
    propagate_default_route_table = optional(bool, true)
    appliance_mode              = optional(bool, false)
  }))
  default = []
}

variable "route_table_names" {
  description = "Names for custom TGW route tables (e.g., ['prod', 'dev', 'shared']). Used for traffic segmentation."
  type        = list(string)
  default     = []
}

variable "route_table_associations" {
  description = "Associate attachments with specific route tables (overrides default)."
  type = list(object({
    attachment  = string  # vpc_attachment name
    route_table = string  # route_table name
  }))
  default = []
}

variable "route_table_propagations" {
  description = "Propagate attachment routes into specific route tables."
  type = list(object({
    attachment  = string
    route_table = string
  }))
  default = []
}

variable "static_routes" {
  description = "Static routes in TGW route tables. Use blackhole=true to drop traffic to a CIDR."
  type = list(object({
    route_table      = string
    destination_cidr = string
    attachment       = optional(string, null)
    blackhole        = optional(bool, false)
  }))
  default = []
}

variable "share_with_principals" {
  description = "List of AWS account IDs or Organization ARNs to share the TGW with via RAM."
  type        = list(string)
  default     = null
}

variable "allow_external_principals" {
  description = "Allow sharing with principals outside the AWS Organization."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
