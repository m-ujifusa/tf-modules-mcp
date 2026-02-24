########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Combined with identity_name to form the full managed identity name."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the managed identity will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the managed identity (e.g., 'eastus', 'westeurope'). Should match the AKS cluster region."
  type        = string
}

########################################
# Identity Configuration
########################################

variable "identity_name" {
  description = "Logical name for this workload identity (e.g., 'external-dns', 'cert-manager', 'app-backend'). Used as a suffix in the managed identity name: '{name_prefix}-{identity_name}'."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.identity_name)) && length(var.identity_name) >= 2
    error_message = "identity_name must be lowercase alphanumeric with hyphens, at least 2 characters, and cannot start or end with a hyphen."
  }
}

########################################
# OIDC Federation
########################################

variable "oidc_issuer_url" {
  description = "OIDC issuer URL from the AKS cluster. Obtain from the aks-cluster module output 'oidc_issuer_url'. This is the trust anchor that allows Azure AD to validate tokens issued by the AKS cluster."
  type        = string

  validation {
    condition     = can(regex("^https://", var.oidc_issuer_url))
    error_message = "oidc_issuer_url must be a valid HTTPS URL."
  }
}

variable "namespace" {
  description = "Kubernetes namespace where the service account lives (e.g., 'external-dns', 'cert-manager', 'default'). Must match the actual namespace in the cluster."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.namespace)) || var.namespace == "default"
    error_message = "namespace must be a valid Kubernetes namespace name: lowercase alphanumeric with hyphens."
  }
}

variable "service_account_name" {
  description = "Kubernetes service account name that will be federated to the Azure managed identity. The service account must be annotated with 'azure.workload.identity/client-id' set to the managed identity's client ID."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.service_account_name)) || var.service_account_name == "default"
    error_message = "service_account_name must be a valid Kubernetes service account name: lowercase alphanumeric with hyphens."
  }
}

########################################
# Role Assignments (Azure RBAC)
########################################

variable "role_assignments" {
  description = <<-EOT
    Map of Azure RBAC role assignments for the managed identity. Each entry grants
    a role at a specific scope. Equivalent to IAM policy attachments in AWS.

    Example:
      role_assignments = {
        dns = {
          scope                = "/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/dnsZones/example.com"
          role_definition_name = "DNS Zone Contributor"
        }
        storage = {
          scope                = "/subscriptions/.../resourceGroups/.../providers/Microsoft.Storage/storageAccounts/myaccount"
          role_definition_name = "Storage Blob Data Contributor"
        }
      }
  EOT
  type = map(object({
    scope                = string
    role_definition_name = string
  }))
  default = {}
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module, KubernetesUsage, ServiceAccount)."
  type        = map(string)
  default     = {}
}
