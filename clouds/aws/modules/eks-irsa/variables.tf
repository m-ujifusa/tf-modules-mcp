########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "role_name_suffix" {
  description = "Suffix appended to the IAM role name. Combined as '{name_prefix}-{role_name_suffix}'. Should describe the service (e.g., 'external-dns', 'cert-manager', 'app-backend')."
  type        = string
}

########################################
# Identity Mode
########################################
#
# Two mechanisms to give pods AWS credentials:
#
# | Mode         | Mechanism                  | Trust Policy         | Requires                    |
# |--------------|----------------------------|----------------------|-----------------------------|
# | IRSA         | OIDC federation            | Federated principal  | OIDC provider on cluster    |
# | Pod Identity | EKS Pod Identity agent     | Service principal    | Pod Identity agent addon    |
#
# IRSA (2019+):
#   - Works everywhere, well-established, most Helm charts expect it
#   - Requires OIDC provider (created in eks-cluster module)
#   - Pod must have service account annotated with role ARN
#   - Cross-account access works natively via OIDC trust
#
# Pod Identity (2023+):
#   - Simpler: no OIDC URLs in trust policies, no service account annotations
#   - AWS manages the association between service account and role
#   - Requires the `eks-pod-identity-agent` addon installed on the cluster
#   - Cross-account requires additional trust configuration
#   - Some older Helm charts may not support it yet
#
# Default is IRSA for maximum compatibility. Use Pod Identity for new
# clusters where you control all workload deployments.
#

variable "use_pod_identity" {
  description = "Use EKS Pod Identity instead of IRSA. Requires the `eks-pod-identity-agent` addon on the cluster. Simpler setup but newer -- default to false for compatibility."
  type        = bool
  default     = false
}

########################################
# Cluster (required for Pod Identity)
########################################

variable "cluster_name" {
  description = "Name of the EKS cluster. Required when use_pod_identity is true."
  type        = string
  default     = null
}

########################################
# OIDC (required for IRSA)
########################################

variable "oidc_provider_arn" {
  description = "ARN of the EKS OIDC provider. Required when use_pod_identity is false. Get this from the eks-cluster module output `oidc_provider_arn`."
  type        = string
  default     = null
}

variable "oidc_provider_url" {
  description = "URL of the EKS OIDC provider (without https://). Required when use_pod_identity is false. Get this from the eks-cluster module output `oidc_provider_url`."
  type        = string
  default     = null
}

########################################
# Service Account Binding
########################################

variable "service_account_namespace" {
  description = "Kubernetes namespace of the service account that will assume this role."
  type        = string
}

variable "service_account_name" {
  description = "Name of the Kubernetes service account that will assume this role. Use '*' to allow any service account in the namespace (less secure, IRSA only)."
  type        = string

  validation {
    condition     = length(var.service_account_name) > 0
    error_message = "Service account name must not be empty."
  }
}

########################################
# IAM Policies
########################################

variable "policy_arns" {
  description = "List of IAM policy ARNs to attach to the role. Use AWS managed policies or custom policy ARNs."
  type        = list(string)
  default     = []
}

variable "inline_policy" {
  description = "Optional inline IAM policy JSON document. Use for one-off policies that don't warrant a standalone managed policy."
  type        = string
  default     = null
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
