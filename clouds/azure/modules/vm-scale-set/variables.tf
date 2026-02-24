########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where resources will be created."
  type        = string
}

variable "location" {
  description = "Azure region for all resources (e.g., 'eastus', 'westeurope')."
  type        = string
}

variable "vmss_name" {
  description = "Name for the VMSS. Combined with name_prefix as '{name_prefix}-{vmss_name}'. Use to describe the workload (e.g., 'web', 'api', 'worker')."
  type        = string
  default     = "app"
}

########################################
# Networking
########################################

variable "subnet_id" {
  description = "Subnet ID to place VMSS instances in. Use a private subnet for app servers, public for bastion hosts."
  type        = string
}

########################################
# Instance Configuration
########################################
#
# Common VM sizes and approximate costs (East US):
#
# | Size              | vCPU | Memory | On-Demand/mo | Spot/mo (est.) | Use Case                         |
# |-------------------|------|--------|--------------|----------------|----------------------------------|
# | Standard_B2s      | 2    | 4 GB   | ~$30         | ~$9            | Bastion, tiny services           |
# | Standard_B2ms     | 2    | 8 GB   | ~$60         | ~$12           | Light web apps, dev              |
# | Standard_D2s_v5   | 2    | 8 GB   | ~$70         | ~$14           | Small web apps, staging          |
# | Standard_D4s_v5   | 4    | 16 GB  | ~$140        | ~$28           | Medium production workloads      |
# | Standard_D8s_v5   | 8    | 32 GB  | ~$281        | ~$56           | Large production workloads       |
# | Standard_F4s_v2   | 4    | 8 GB   | ~$122        | ~$24           | CPU-intensive (builds, encoding) |
# | Standard_E4s_v5   | 4    | 32 GB  | ~$182        | ~$36           | Memory-intensive (caching, Java) |
#

variable "vm_size" {
  description = "Azure VM size for scale set instances. See cost table above."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "source_image_reference" {
  description = "OS image for VMSS instances. Common: Canonical/ubuntu-24_04-lts, Canonical/0001-com-ubuntu-server-jammy/22_04-lts."
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = string
  })
  default = {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

variable "admin_username" {
  description = "Admin username for SSH access to VMSS instances."
  type        = string
  default     = "azureuser"
}

variable "admin_ssh_public_key" {
  description = "SSH public key for admin access. Use `file(\"~/.ssh/id_rsa.pub\")` or generate with `ssh-keygen`."
  type        = string
}

variable "custom_data" {
  description = "Base64-encoded custom data (cloud-init script). Use `filebase64(\"scripts/init.sh\")` or `base64encode(templatefile(\"scripts/init.sh\", { ... }))`."
  type        = string
  default     = null
}

########################################
# OS Disk
########################################

variable "os_disk_size_gb" {
  description = "OS disk size in GB. Minimum depends on the image (typically 30 GB for Ubuntu)."
  type        = number
  default     = 30

  validation {
    condition     = var.os_disk_size_gb >= 30
    error_message = "Must be at least 30 GB."
  }
}

variable "os_disk_type" {
  description = <<-EOT
    OS disk storage type.

    | Type            | IOPS (max) | Throughput  | Cost/GB/mo | Use Case                  |
    |-----------------|------------|-------------|------------|---------------------------|
    | Standard_LRS    | 500        | 60 MB/s     | ~$0.04     | Dev, testing              |
    | StandardSSD_LRS | 6,000      | 750 MB/s    | ~$0.075    | Light production          |
    | Premium_LRS     | 20,000     | 900 MB/s    | ~$0.135    | Production, IO-intensive  |
  EOT
  type        = string
  default     = "Premium_LRS"

  validation {
    condition     = contains(["Standard_LRS", "StandardSSD_LRS", "Premium_LRS"], var.os_disk_type)
    error_message = "Must be Standard_LRS, StandardSSD_LRS, or Premium_LRS."
  }
}

variable "os_disk_encryption_enabled" {
  description = "Enable encryption at host for OS disks. Requires the EncryptionAtHost feature registered on the subscription."
  type        = bool
  default     = true
}

########################################
# Capacity & Pricing
########################################
#
# | priority | Result                                                                    |
# |----------|---------------------------------------------------------------------------|
# | Regular  | Standard on-demand instances. Stable, predictable cost.                   |
# | Spot     | ~60-80% cheaper, can be evicted. Use for fault-tolerant workloads.        |
#

variable "instances" {
  description = "Desired number of VM instances in the scale set."
  type        = number
  default     = 2

  validation {
    condition     = var.instances >= 0
    error_message = "Must be 0 or greater."
  }
}

variable "priority" {
  description = "VM priority: 'Regular' (on-demand) or 'Spot' (preemptible, ~60-80% cheaper)."
  type        = string
  default     = "Regular"

  validation {
    condition     = contains(["Regular", "Spot"], var.priority)
    error_message = "Must be Regular or Spot."
  }
}

variable "eviction_policy" {
  description = "Eviction policy for Spot VMs: 'Deallocate' (keep disk, stop billing compute) or 'Delete' (remove entirely). Only used when priority is Spot."
  type        = string
  default     = "Deallocate"

  validation {
    condition     = contains(["Deallocate", "Delete"], var.eviction_policy)
    error_message = "Must be Deallocate or Delete."
  }
}

variable "max_bid_price" {
  description = "Maximum price per hour for Spot VMs. Set to -1 for market price (recommended). Only used when priority is Spot."
  type        = number
  default     = -1
}

########################################
# Autoscaling
########################################

variable "enable_autoscaling" {
  description = "Enable Azure Monitor autoscale based on CPU utilization. Creates an autoscale setting with scale-out and scale-in rules."
  type        = bool
  default     = true
}

variable "min_instances" {
  description = "Minimum number of instances for autoscaling. Only used when enable_autoscaling is true."
  type        = number
  default     = 1

  validation {
    condition     = var.min_instances >= 0
    error_message = "Must be 0 or greater."
  }
}

variable "max_instances" {
  description = "Maximum number of instances for autoscaling. Only used when enable_autoscaling is true."
  type        = number
  default     = 4

  validation {
    condition     = var.max_instances >= 1
    error_message = "Must be at least 1."
  }
}

variable "target_cpu_utilization" {
  description = "Target average CPU utilization (%) for autoscaling. Scale out above this threshold, scale in below (threshold - 10)."
  type        = number
  default     = 60

  validation {
    condition     = var.target_cpu_utilization > 0 && var.target_cpu_utilization <= 100
    error_message = "Must be between 1 and 100."
  }
}

########################################
# Health & Upgrades
########################################

variable "health_probe_id" {
  description = "Load balancer health probe ID for application health monitoring. Enables automatic instance repair when paired with a load balancer."
  type        = string
  default     = null
}

variable "upgrade_mode" {
  description = "How OS and application updates are applied to instances: 'Automatic' (Azure-managed), 'Manual' (you trigger), or 'Rolling' (gradual rollout)."
  type        = string
  default     = "Automatic"

  validation {
    condition     = contains(["Automatic", "Manual", "Rolling"], var.upgrade_mode)
    error_message = "Must be Automatic, Manual, or Rolling."
  }
}

########################################
# Availability Zones
########################################

variable "zones" {
  description = "Availability zones for VMSS instances. Use ['1', '2', '3'] for production HA. Empty list for no zone pinning."
  type        = list(string)
  default     = []
}

########################################
# Identity
########################################

variable "enable_managed_identity" {
  description = "Assign a system-assigned managed identity to VMSS instances. Enables passwordless access to Azure services (Key Vault, Storage, etc.)."
  type        = bool
  default     = true
}

########################################
# Security
########################################

variable "ingress_rules" {
  description = "Inbound NSG rules for VMSS instances. Each rule allows traffic from a CIDR range or service tag."
  type = list(object({
    name                       = string
    priority                   = number
    protocol                   = string
    destination_port_range     = optional(string)
    destination_port_ranges    = optional(list(string))
    source_address_prefix      = optional(string, "*")
    destination_address_prefix = optional(string, "*")
  }))
  default = []
}

variable "additional_nsg_ids" {
  description = "List of additional NSG IDs to associate with VMSS instances. A default NSG is always created; these are extras applied at the subnet level outside this module."
  type        = list(string)
  default     = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
