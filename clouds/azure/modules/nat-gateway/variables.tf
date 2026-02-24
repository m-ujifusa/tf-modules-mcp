########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). NAT Gateway will be '<name_prefix>-nat', public IPs '<name_prefix>-nat-ip-N'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the NAT Gateway will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the NAT Gateway (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# NAT Gateway Configuration
########################################

variable "public_ip_count" {
  description = "Number of public IPs to allocate to the NAT Gateway. More IPs allow more concurrent outbound connections (64,512 SNAT ports per IP)."
  type        = number
  default     = 1

  validation {
    condition     = var.public_ip_count >= 1 && var.public_ip_count <= 16
    error_message = "public_ip_count must be between 1 and 16."
  }
}

variable "idle_timeout" {
  description = "Idle timeout in minutes for TCP connections. Minimum 4, maximum 120."
  type        = number
  default     = 4

  validation {
    condition     = var.idle_timeout >= 4 && var.idle_timeout <= 120
    error_message = "idle_timeout must be between 4 and 120 minutes."
  }
}

variable "zones" {
  description = "Availability zones for the NAT Gateway and its public IPs. For zonal deployment use a single zone (e.g., ['1']). Empty list means no zone pinning."
  type        = list(string)
  default     = []
}

########################################
# Subnet Associations
########################################

variable "subnet_ids" {
  description = "List of subnet resource IDs to associate with this NAT Gateway. All outbound traffic from these subnets will use the NAT Gateway."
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
