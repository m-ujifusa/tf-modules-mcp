########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Combined with container_app_name to form '<prefix>-<app-name>'."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.name_prefix))
    error_message = "name_prefix must be lowercase alphanumeric with hyphens, and cannot start or end with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group where the Container App will be created."
  type        = string
}

variable "location" {
  description = "Azure region for all resources (e.g., 'eastus', 'westeurope'). Should match the Container App Environment region."
  type        = string
}

########################################
# Container App Identity
########################################

variable "container_app_name" {
  description = "Short name for the Container App. Combined with name_prefix to form the full name: '<prefix>-<app-name>' (e.g., 'api' becomes 'myapp-prod-api')."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.container_app_name)) && length(var.container_app_name) <= 32
    error_message = "container_app_name must be lowercase alphanumeric with hyphens, cannot start or end with a hyphen, and must be 32 characters or fewer."
  }
}

variable "container_app_environment_id" {
  description = "ID of the Container App Environment to deploy into. Get this from the container-app-environment module's environment_id output."
  type        = string
}

variable "revision_mode" {
  description = "Revision mode for the Container App. 'Single' replaces the active revision on each deploy. 'Multiple' keeps old revisions for traffic splitting and blue-green deploys."
  type        = string
  default     = "Single"

  validation {
    condition     = contains(["Single", "Multiple"], var.revision_mode)
    error_message = "revision_mode must be 'Single' or 'Multiple'."
  }
}

########################################
# Containers
########################################

variable "containers" {
  description = <<-EOT
    List of containers to run in the Container App. Each container defines an image,
    resource allocation, and optional environment variables/commands.

    cpu/memory follow Container Apps constraints:
      0.25 vCPU -> 0.5 Gi memory
      0.5  vCPU -> 1.0 Gi memory
      1.0  vCPU -> 2.0 Gi memory
      2.0  vCPU -> 4.0 Gi memory
      4.0  vCPU -> 8.0 Gi memory

    secret_env maps environment variable names to secret names defined in var.secrets.
  EOT
  type = list(object({
    name       = string
    image      = string
    cpu        = number
    memory     = string
    env        = optional(map(string), {})
    secret_env = optional(map(string), {})
    command    = optional(list(string), null)
    args       = optional(list(string), null)
  }))

  validation {
    condition     = length(var.containers) >= 1
    error_message = "At least one container is required."
  }
}

########################################
# Scaling
########################################

variable "min_replicas" {
  description = "Minimum number of replicas. Set to 0 for scale-to-zero (saves cost when idle, but adds cold-start latency). Set to 1+ for always-on production workloads."
  type        = number
  default     = 0

  validation {
    condition     = var.min_replicas >= 0 && var.min_replicas <= 300
    error_message = "min_replicas must be between 0 and 300."
  }
}

variable "max_replicas" {
  description = "Maximum number of replicas for autoscaling. Container Apps scales between min and max based on scaling rules."
  type        = number
  default     = 10

  validation {
    condition     = var.max_replicas >= 1 && var.max_replicas <= 300
    error_message = "max_replicas must be between 1 and 300."
  }
}

variable "scaling_rules" {
  description = <<-EOT
    Scaling rules that trigger autoscaling between min_replicas and max_replicas.

    Supported types:
      - "http":   Scale based on concurrent HTTP requests. metadata: { concurrentRequests = "10" }
      - "custom": KEDA-based custom scalers. metadata: { type = "azure-queue", queueName = "myqueue", ... }

    If no scaling rules are provided, Container Apps uses default HTTP scaling (10 concurrent requests per replica).
  EOT
  type = list(object({
    name     = string
    type     = string
    metadata = map(string)
  }))
  default = []

  validation {
    condition     = alltrue([for r in var.scaling_rules : contains(["http", "custom"], r.type)])
    error_message = "Each scaling rule type must be 'http' or 'custom'."
  }
}

########################################
# Ingress
########################################

variable "ingress" {
  description = <<-EOT
    Ingress configuration for HTTP/HTTPS traffic. If null, the Container App has no HTTP endpoint
    (useful for background workers, queue processors).

    external_enabled: true = accessible from internet, false = only from within the Container App Environment / VNet.
    target_port:      the port your container listens on.
    transport:        "auto" (HTTP/1.1 + HTTP/2), "http" (HTTP/1.1 only), "http2", or "tcp".
    traffic_weight:   controls traffic distribution across revisions (for blue-green/canary deploys).
  EOT
  type = object({
    external_enabled = bool
    target_port      = number
    transport        = optional(string, "auto")
    traffic_weight = optional(object({
      percentage      = optional(number, 100)
      latest_revision = optional(bool, true)
      revision_suffix = optional(string, null)
    }), null)
  })
  default = null
}

########################################
# Container Registry
########################################

variable "registries" {
  description = <<-EOT
    Container registries to authenticate with for pulling images. Supports both
    credential-based and managed identity authentication.

    For ACR with managed identity (recommended):
      { server = "myacr.azurecr.io", identity = azurerm_user_assigned_identity.id, username = null, password_secret_name = null }

    For credential-based registries:
      { server = "registry.example.com", username = "user", password_secret_name = "reg-password", identity = null }
      (the password must also be defined in var.secrets)
  EOT
  type = list(object({
    server               = string
    username             = optional(string, null)
    password_secret_name = optional(string, null)
    identity             = optional(string, null)
  }))
  default = []
}

########################################
# Secrets
########################################

variable "secrets" {
  description = "List of secrets available to the Container App. Referenced by name in container environment variables (secret_env) and registry password_secret_name."
  type = list(object({
    name  = string
    value = string
  }))
  default   = []
  sensitive = true
}

########################################
# Identity
########################################

variable "enable_managed_identity" {
  description = "Enable managed identity for the Container App. Required for ACR pull with managed identity, Key Vault access, and workload identity federation."
  type        = bool
  default     = true
}

variable "identity_type" {
  description = "Type of managed identity. 'SystemAssigned' is simpler (Azure manages lifecycle). 'UserAssigned' allows pre-creating the identity for role assignments before the app exists."
  type        = string
  default     = "SystemAssigned"

  validation {
    condition     = contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], var.identity_type)
    error_message = "identity_type must be 'SystemAssigned', 'UserAssigned', or 'SystemAssigned, UserAssigned'."
  }
}

variable "user_assigned_identity_ids" {
  description = "List of User Assigned Managed Identity IDs to assign. Required when identity_type includes 'UserAssigned'."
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
