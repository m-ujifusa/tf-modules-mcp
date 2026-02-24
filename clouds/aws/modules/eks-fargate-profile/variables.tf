########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "profile_name" {
  description = "Name for the Fargate profile. Combined with name_prefix as '{name_prefix}-{profile_name}'. Use to describe the workload (e.g., 'coredns', 'monitoring')."
  type        = string
}

########################################
# Cluster
########################################

variable "cluster_name" {
  description = "Name of the EKS cluster to attach this Fargate profile to."
  type        = string
}

########################################
# Networking
########################################

variable "subnet_ids" {
  description = "List of private subnet IDs for Fargate pods. Must be private subnets -- Fargate does not support public subnets."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 1
    error_message = "At least one private subnet ID is required."
  }
}

########################################
# Selectors
########################################
#
# Each selector matches pods by namespace and optional labels.
# A pod runs on Fargate if it matches ANY selector (OR logic).
# Within a selector, namespace is required and all labels must match (AND logic).
#
# Example: to run all pods in the "monitoring" namespace on Fargate:
#   selectors = [{ namespace = "monitoring" }]
#
# Example: to run only pods with a specific label:
#   selectors = [{ namespace = "app", labels = { "fargate" = "true" } }]
#

variable "selectors" {
  description = "List of Fargate profile selectors. Each selector matches pods by namespace (required) and optional labels. A pod runs on Fargate if it matches ANY selector."
  type = list(object({
    namespace = string
    labels    = optional(map(string), {})
  }))

  validation {
    condition     = length(var.selectors) >= 1
    error_message = "At least one selector is required."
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
