########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS cluster. AWS supports N-3 minor versions. Check `aws eks describe-addon-versions` for compatibility."
  type        = string
  default     = "1.31"
}

########################################
# Networking
########################################

variable "vpc_id" {
  description = "ID of the VPC where the cluster will be created."
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the EKS control plane ENIs. Use private subnets for production. Must span at least 2 AZs."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "EKS requires subnets in at least 2 availability zones."
  }
}

########################################
# Endpoint Access
########################################
#
# | public | private | Result                                                              |
# |--------|---------|---------------------------------------------------------------------|
# | true   | false   | kubectl from internet only. Simple but least secure.                |
# | true   | true    | kubectl from internet + within VPC. Good for transition periods.    |
# | false  | true    | kubectl from within VPC only. Most secure, requires VPN/bastion.    |
#

variable "endpoint_public_access" {
  description = "Enable public API server endpoint. Set false for production clusters accessed only via VPN/bastion."
  type        = bool
  default     = true
}

variable "endpoint_private_access" {
  description = "Enable private API server endpoint. Required if workloads in the VPC need to reach the API server without going through the internet."
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public API endpoint. Only applies when endpoint_public_access is true. Default allows all -- restrict to your IP/office CIDR in production."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

########################################
# Control Plane Logging
########################################

variable "enabled_log_types" {
  description = "List of EKS control plane log types to enable. Options: api, audit, authenticator, controllerManager, scheduler. All enabled by default -- disable selectively to reduce CloudWatch costs."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  validation {
    condition     = alltrue([for l in var.enabled_log_types : contains(["api", "audit", "authenticator", "controllerManager", "scheduler"], l)])
    error_message = "Valid log types: api, audit, authenticator, controllerManager, scheduler."
  }
}

variable "log_retention_days" {
  description = "Number of days to retain control plane logs in CloudWatch. Common values: 7 (dev), 30 (staging), 90 (production)."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "Must be a valid CloudWatch Logs retention value."
  }
}

########################################
# Encryption
########################################

variable "enable_secrets_encryption" {
  description = "Enable envelope encryption of Kubernetes secrets using a KMS key. Adds ~$1/mo for the KMS key plus $0.03 per 10k API calls."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN of an existing KMS key for secrets encryption. If null and enable_secrets_encryption is true, a new key is created."
  type        = string
  default     = null
}

########################################
# Addons
########################################

variable "cluster_addons" {
  description = "Map of EKS managed addons to install. Key is addon name, value is an object with optional `addon_version` and `resolve_conflicts_on_update`. Defaults include vpc-cni, coredns, and kube-proxy."
  type = map(object({
    addon_version               = optional(string)
    resolve_conflicts_on_update = optional(string, "OVERWRITE")
  }))
  default = {
    vpc-cni = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    coredns = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    kube-proxy = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
  }
}

########################################
# Access
########################################

variable "authentication_mode" {
  description = "Authentication mode for the cluster. API_AND_CONFIG_MAP allows both aws-auth ConfigMap and EKS access entries. API is the newer, recommended approach."
  type        = string
  default     = "API_AND_CONFIG_MAP"

  validation {
    condition     = contains(["API", "API_AND_CONFIG_MAP", "CONFIG_MAP"], var.authentication_mode)
    error_message = "Must be API, API_AND_CONFIG_MAP, or CONFIG_MAP."
  }
}

variable "access_entries" {
  description = "Map of IAM principal ARNs to grant cluster access. Key is a friendly name, value includes the principal ARN and Kubernetes groups. Only used when authentication_mode includes API."
  type = map(object({
    principal_arn = string
    type          = optional(string, "STANDARD")
    policy_associations = optional(map(object({
      policy_arn = string
      access_scope = object({
        type       = string
        namespaces = optional(list(string))
      })
    })), {})
  }))
  default = {}
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
