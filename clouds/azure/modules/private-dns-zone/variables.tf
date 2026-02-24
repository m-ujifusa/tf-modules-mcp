########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix used for resource names other than the DNS zone itself (e.g., VNet link names)."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the private DNS zone will be created."
  type        = string
}

########################################
# DNS Zone
########################################

variable "zone_name" {
  description = "Name of the private DNS zone. For Azure private endpoints use the prescribed privatelink names (e.g., 'privatelink.blob.core.windows.net'). For custom internal domains use any valid DNS name (e.g., 'internal.example.com')."
  type        = string
}

########################################
# VNet Links
########################################

variable "vnet_links" {
  description = "List of VNets to link to this private DNS zone. Resources in linked VNets can resolve zone records."
  type = list(object({
    name              = string
    vnet_id           = string
    auto_registration = optional(bool, false)
  }))
  default = []
}

########################################
# Static DNS Records
########################################

variable "a_records" {
  description = "List of static A records to create in the zone. Useful for on-premises IPs or fixed internal endpoints."
  type = list(object({
    name    = string
    ttl     = optional(number, 300)
    records = list(string)
  }))
  default = []
}

variable "cname_records" {
  description = "List of static CNAME records to create in the zone."
  type = list(object({
    name   = string
    ttl    = optional(number, 300)
    record = string
  }))
  default = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags."
  type        = map(string)
  default     = {}
}
