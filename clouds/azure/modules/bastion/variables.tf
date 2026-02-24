########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Bastion will be '<name_prefix>-bastion', public IP '<name_prefix>-bastion-ip'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where Bastion will be created."
  type        = string
}

variable "location" {
  description = "Azure region for Bastion (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Bastion Configuration
########################################

variable "subnet_id" {
  description = "Resource ID of the AzureBastionSubnet subnet. MUST be a subnet named exactly 'AzureBastionSubnet' with a minimum /26 address prefix (64 IPs). Smaller subnets or other names will fail."
  type        = string
}

variable "sku" {
  description = "Bastion SKU tier. 'Basic' provides core RDP/SSH. 'Standard' adds tunneling, file copy, and shareable links (~$210/mo). 'Developer' is free but has no SLA and limited features."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Developer"], var.sku)
    error_message = "sku must be 'Basic', 'Standard', or 'Developer'."
  }
}

variable "tunneling_enabled" {
  description = "Enable native client tunneling (SSH/RDP via Azure CLI). Standard SKU only. Requires tunneling_enabled = true to use 'az network bastion ssh/rdp' commands."
  type        = bool
  default     = true
}

variable "file_copy_enabled" {
  description = "Enable file copy between local machine and target VM. Standard SKU only."
  type        = bool
  default     = true
}

variable "copy_paste_enabled" {
  description = "Enable copy/paste between local machine and target VM. Supported across all SKUs."
  type        = bool
  default     = true
}

variable "shareable_link_enabled" {
  description = "Enable shareable links for Bastion connections. Standard SKU only. Allows sharing time-limited RDP/SSH links."
  type        = bool
  default     = false
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
