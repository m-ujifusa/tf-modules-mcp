########################################
# Estimated Monthly Costs (all regions)
########################################
#
# Resource Group:       Free
# Management Lock:      Free
#
# This module has no direct cost. It's a logical container for resources
# in other modules. Costs accumulate from resources deployed inside it.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "resource-group"
  })
}

########################################
# Resource Group
########################################

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-rg"
  location = var.location

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-rg"
  })
}

########################################
# Management Lock (optional)
########################################
#
# Locks prevent accidental deletion or modification of the resource group
# and all resources inside it.
#
# | lock_level    | Effect                                                       |
# |---------------|--------------------------------------------------------------|
# | CanNotDelete  | Resources can be modified but not deleted (recommended prod) |
# | ReadOnly      | Resources cannot be modified or deleted (strict compliance)  |
# | null          | No lock (default)                                            |
#

resource "azurerm_management_lock" "this" {
  count = var.lock_level != null ? 1 : 0

  name       = "${var.name_prefix}-rg-lock"
  scope      = azurerm_resource_group.this.id
  lock_level = var.lock_level
  notes      = var.lock_notes
}
