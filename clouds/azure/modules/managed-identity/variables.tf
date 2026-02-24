########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Identity name will be '<name_prefix>-identity'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where the managed identity will be created."
  type        = string
}

variable "location" {
  description = "Azure region for the managed identity (e.g., 'eastus', 'westeurope')."
  type        = string
}

########################################
# Role Assignments
########################################

variable "role_assignments" {
  description = "List of role assignments to attach to this identity. Each entry specifies a scope (resource ID or subscription/RG) and a built-in role definition name."
  type = list(object({
    scope                = string
    role_definition_name = string
  }))
  default = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags (ManagedBy, Module)."
  type        = map(string)
  default     = {}
}
