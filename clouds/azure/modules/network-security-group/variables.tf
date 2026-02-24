########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). NSG name will be '<name_prefix>-nsg'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the NSG will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the NSG (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Security Rules
########################################

variable "security_rules" {
  description = "List of security rules to add to the NSG. Rules are evaluated by priority (lowest number = highest priority, range 100-4096)."
  type = list(object({
    name                       = string
    priority                   = number
    direction                  = string # "Inbound" or "Outbound"
    access                     = string # "Allow" or "Deny"
    protocol                   = string # "Tcp", "Udp", "Icmp", "Esp", "Ah", or "*"
    source_port_range          = optional(string, "*")
    destination_port_range     = optional(string, null)
    destination_port_ranges    = optional(list(string), null)
    source_address_prefix      = optional(string, "*")
    destination_address_prefix = optional(string, "*")
    description                = optional(string, "")
  }))
  default = []
}

########################################
# Subnet Associations
########################################

variable "subnet_ids" {
  description = "List of subnet resource IDs to associate with this NSG. One NSG can be applied to multiple subnets."
  type        = list(string)
  default     = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
