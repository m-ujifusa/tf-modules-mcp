########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to resource names and tags (e.g., 'myapp-prod'). Used for identification, not in the node pool name itself (AKS limits node pool names to 12 chars)."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group containing the AKS cluster."
  type        = string
}

variable "location" {
  description = "Azure region for the node pool (e.g., 'eastus', 'westeurope'). Must match the AKS cluster's region."
  type        = string
}

########################################
# Cluster
########################################

variable "cluster_id" {
  description = "ID of the AKS cluster to attach this node pool to. Use the `cluster_id` output from the aks-cluster module."
  type        = string
}

########################################
# Node Pool Identity
########################################

variable "node_pool_name" {
  description = "Short name for the node pool (e.g., 'workers', 'gpu', 'spot'). Must be 1-12 lowercase alphanumeric characters (AKS limitation)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,11}$", var.node_pool_name))
    error_message = "Must be 1-12 lowercase alphanumeric characters, starting with a letter."
  }
}

########################################
# VM Size
########################################
#
# Common VM sizes and approximate monthly costs (East US, on-demand):
#
# | VM Size               | vCPU | RAM    | GPU | Cost/mo  | Use Case                      |
# |------------------------|------|--------|-----|----------|-------------------------------|
# | Standard_D2s_v5        | 2    | 8 GB   | --  | ~$70     | Small workloads, dev          |
# | Standard_D4s_v5        | 4    | 16 GB  | --  | ~$140    | General purpose, web APIs     |
# | Standard_D8s_v5        | 8    | 32 GB  | --  | ~$281    | Medium workloads, databases   |
# | Standard_D16s_v5       | 16   | 64 GB  | --  | ~$562    | Large workloads, data proc.   |
# | Standard_E4s_v5        | 4    | 32 GB  | --  | ~$182    | Memory-intensive (caching)    |
# | Standard_F4s_v2        | 4    | 8 GB   | --  | ~$122    | CPU-intensive (batch, build)  |
# | Standard_NC6s_v3       | 6    | 112 GB | 1   | ~$913    | ML inference, GPU workloads   |
# | Standard_NC12s_v3      | 12   | 224 GB | 2   | ~$1,826  | ML training, heavy GPU        |
#
# Spot pricing is typically 60-80% less than on-demand.
#

variable "vm_size" {
  description = "Azure VM size for nodes in this pool. See the cost table above for common options."
  type        = string
  default     = "Standard_D4s_v5"
}

########################################
# Node Count & Autoscaling
########################################

variable "node_count" {
  description = "Fixed number of nodes when autoscaling is disabled. Ignored when `enable_autoscaling` is true."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 0 && var.node_count <= 1000
    error_message = "Must be between 0 and 1000."
  }
}

variable "enable_autoscaling" {
  description = "Enable the Kubernetes cluster autoscaler for this node pool. When enabled, `min_count` and `max_count` are required."
  type        = bool
  default     = true
}

variable "min_count" {
  description = "Minimum number of nodes when autoscaling is enabled. The autoscaler will not scale below this."
  type        = number
  default     = 1

  validation {
    condition     = var.min_count >= 0 && var.min_count <= 1000
    error_message = "Must be between 0 and 1000."
  }
}

variable "max_count" {
  description = "Maximum number of nodes when autoscaling is enabled. Set based on budget and workload needs."
  type        = number
  default     = 10

  validation {
    condition     = var.max_count >= 1 && var.max_count <= 1000
    error_message = "Must be between 1 and 1000."
  }
}

########################################
# OS Disk
########################################

variable "os_disk_size_gb" {
  description = "OS disk size in GB. Minimum 30 GB. Larger disks provide more IOPS. Use Ephemeral disk type to avoid separate disk charges."
  type        = number
  default     = 128

  validation {
    condition     = var.os_disk_size_gb >= 30 && var.os_disk_size_gb <= 2048
    error_message = "Must be between 30 and 2048 GB."
  }
}

variable "os_disk_type" {
  description = "OS disk type: 'Managed' (persistent Premium SSD, extra cost) or 'Ephemeral' (uses VM cache/temp disk, faster, no extra cost, but limited by VM cache size)."
  type        = string
  default     = "Managed"

  validation {
    condition     = contains(["Managed", "Ephemeral"], var.os_disk_type)
    error_message = "Must be Managed or Ephemeral."
  }
}

########################################
# Availability Zones
########################################

variable "availability_zones" {
  description = "Availability zones for the node pool. Use ['1', '2', '3'] for production HA. Empty list for no zone preference (dev/test)."
  type        = list(string)
  default     = ["1", "2", "3"]
}

########################################
# Networking
########################################

variable "subnet_id" {
  description = "Subnet ID for the node pool. Nodes and pods (with Azure CNI) get IPs from this subnet. Should have enough address space for max_count * max_pods."
  type        = string
}

variable "max_pods" {
  description = "Maximum number of pods per node. Azure CNI default is 30 (each pod gets a VNet IP). Kubenet supports up to 110. Affects subnet IP planning."
  type        = number
  default     = 30

  validation {
    condition     = var.max_pods >= 10 && var.max_pods <= 250
    error_message = "Must be between 10 and 250."
  }
}

########################################
# Labels & Taints
########################################

variable "node_labels" {
  description = "Kubernetes labels applied to all nodes in this pool. Use for pod scheduling with nodeSelector or nodeAffinity (e.g., { workload = 'api', tier = 'frontend' })."
  type        = map(string)
  default     = {}
}

variable "node_taints" {
  description = "Kubernetes taints applied to nodes. Pods must tolerate taints to be scheduled. Format: 'key=value:Effect' (e.g., ['workload=gpu:NoSchedule', 'dedicated=ml:PreferNoSchedule'])."
  type        = list(string)
  default     = []
}

########################################
# Spot Instances
########################################
# Spot VMs are unused Azure capacity at up to 80% discount.
# Azure can evict them at any time. Best for:
#   - Batch processing, CI/CD jobs
#   - Stateless, fault-tolerant workloads
#   - Dev/test environments
# NOT recommended for stateful or latency-sensitive workloads.

variable "enable_spot" {
  description = "Use Spot VMs for this node pool. Spot VMs are up to 80% cheaper but can be evicted at any time. Eviction policy is set to 'Delete' (nodes are removed, not deallocated)."
  type        = bool
  default     = false
}

variable "spot_max_price" {
  description = "Maximum price per hour you're willing to pay for Spot VMs. Set to -1 to pay up to the on-demand price (recommended -- avoids setting a stale cap). Only used when `enable_spot` is true."
  type        = number
  default     = -1
}

########################################
# Upgrade Settings
########################################

variable "max_surge" {
  description = "Max surge for rolling upgrades. Can be a number (e.g., '1') or percentage (e.g., '33%'). Controls how many extra nodes are created during an upgrade. Higher = faster upgrades but more temporary cost."
  type        = string
  default     = "33%"
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
