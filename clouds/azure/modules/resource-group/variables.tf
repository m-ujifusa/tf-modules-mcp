########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Resource group will be named '<name_prefix>-rg'."
  type        = string
}

variable "location" {
  description = "Azure region for the resource group (e.g., 'eastus', 'westeurope', 'eastus2')."
  type        = string
}

########################################
# Management Lock
########################################

variable "lock_level" {
  description = "Management lock level. 'CanNotDelete' prevents deletion but allows modifications (recommended for production). 'ReadOnly' prevents all changes. Null disables locking."
  type        = string
  default     = null

  validation {
    condition     = var.lock_level == null || contains(["CanNotDelete", "ReadOnly"], var.lock_level)
    error_message = "lock_level must be null, 'CanNotDelete', or 'ReadOnly'."
  }
}

variable "lock_notes" {
  description = "Human-readable notes explaining the purpose of the management lock. Visible in the Azure portal."
  type        = string
  default     = "Managed by Terraform — do not delete without removing this lock first."
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags."
  type        = map(string)
  default     = {}
}
