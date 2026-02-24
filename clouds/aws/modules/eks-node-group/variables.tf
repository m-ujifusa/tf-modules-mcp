########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "node_group_name" {
  description = "Name for the node group. Combined with name_prefix as '{name_prefix}-{node_group_name}'. Use to distinguish groups like 'general', 'gpu', 'spot'."
  type        = string
  default     = "general"
}

########################################
# Cluster
########################################

variable "cluster_name" {
  description = "Name of the EKS cluster to attach this node group to."
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version for the node group AMI. Should match or be within one minor version of the cluster. If null, uses the cluster's current version."
  type        = string
  default     = null
}

########################################
# Networking
########################################

variable "subnet_ids" {
  description = "List of subnet IDs to launch nodes in. Use private subnets for production workloads."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 1
    error_message = "At least one subnet ID is required."
  }
}

########################################
# Instance Configuration
########################################
#
# Common instance types and approximate on-demand costs (us-east-1):
#
# | Type          | vCPU | Memory | On-Demand/mo | Spot/mo (est.) | Use Case                          |
# |---------------|------|--------|--------------|----------------|-----------------------------------|
# | t3.medium     | 2    | 4 GB   | ~$30         | ~$9-12         | Dev, light workloads              |
# | t3.large      | 2    | 8 GB   | ~$60         | ~$18-24        | Small apps, staging               |
# | m5.large      | 2    | 8 GB   | ~$70         | ~$21-28        | General purpose production        |
# | m5.xlarge     | 4    | 16 GB  | ~$140        | ~$42-56        | Medium production workloads       |
# | m5.2xlarge    | 8    | 32 GB  | ~$280        | ~$84-112       | Large production workloads        |
# | c5.xlarge     | 4    | 8 GB   | ~$124        | ~$37-50        | CPU-intensive (builds, batch)     |
# | r5.xlarge     | 4    | 32 GB  | ~$182        | ~$55-73        | Memory-intensive (caching, Java)  |
#
# Spot pricing fluctuates. Estimates above are ~30-40% of on-demand.
#

variable "instance_types" {
  description = "List of EC2 instance types for the node group. Multiple types improve spot availability and scheduling flexibility. First type is preferred."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "capacity_type" {
  description = "Capacity type: ON_DEMAND for stable workloads, SPOT for cost savings (~60-70% cheaper) on fault-tolerant workloads. Spot nodes can be reclaimed with 2 min warning."
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.capacity_type)
    error_message = "Must be ON_DEMAND or SPOT."
  }
}

variable "ami_type" {
  description = "AMI type for the nodes. AL2023_x86_64_STANDARD is the latest Amazon Linux 2023 EKS-optimized AMI. Use BOTTLEROCKET_x86_64 for a minimal, security-focused OS."
  type        = string
  default     = "AL2023_x86_64_STANDARD"

  validation {
    condition = contains([
      "AL2023_x86_64_STANDARD",
      "AL2023_ARM_64_STANDARD",
      "AL2_x86_64",
      "AL2_ARM_64",
      "BOTTLEROCKET_x86_64",
      "BOTTLEROCKET_ARM_64",
    ], var.ami_type)
    error_message = "Must be a valid EKS AMI type."
  }
}

variable "disk_size_gb" {
  description = "Root EBS volume size in GB. 20 GB is fine for most workloads. Increase for image-heavy or logging-intensive nodes."
  type        = number
  default     = 20

  validation {
    condition     = var.disk_size_gb >= 20
    error_message = "Minimum disk size is 20 GB."
  }
}

########################################
# Scaling
########################################

variable "desired_size" {
  description = "Desired number of nodes. Must be between min_size and max_size."
  type        = number
  default     = 2
}

variable "min_size" {
  description = "Minimum number of nodes. Set to 0 to allow scaling to zero (e.g., spot groups, off-hours)."
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of nodes. Set based on your expected peak + headroom for rolling updates."
  type        = number
  default     = 5
}

variable "max_unavailable" {
  description = "Maximum number of nodes unavailable during a rolling update. Higher values = faster updates but less capacity during rollout."
  type        = number
  default     = 1
}

########################################
# Kubernetes Labels and Taints
########################################

variable "labels" {
  description = "Kubernetes labels applied to all nodes in this group. Use for node selectors and affinity rules (e.g., {'workload' = 'general', 'team' = 'platform'})."
  type        = map(string)
  default     = {}
}

variable "taints" {
  description = "Kubernetes taints applied to nodes. Use to repel pods that don't tolerate the taint (e.g., dedicated GPU nodes, spot-only groups)."
  type = list(object({
    key    = string
    value  = optional(string)
    effect = string
  }))
  default = []

  validation {
    condition     = alltrue([for t in var.taints : contains(["NO_SCHEDULE", "NO_EXECUTE", "PREFER_NO_SCHEDULE"], t.effect)])
    error_message = "Taint effect must be NO_SCHEDULE, NO_EXECUTE, or PREFER_NO_SCHEDULE."
  }
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
