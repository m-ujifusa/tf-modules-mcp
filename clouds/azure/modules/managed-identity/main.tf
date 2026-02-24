########################################
# Estimated Monthly Costs (East US)
########################################
#
# User Assigned Managed Identity:
#   Identity:              Free
#   Role Assignments:      Free (Azure RBAC is free)
#
# Typical dev:   $0/mo
# Typical prod:  $0/mo (identity itself is free)
#
# Note: Costs arise from the resources the identity accesses,
# not from the identity itself.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "managed-identity"
  })
}

########################################
# User Assigned Managed Identity
########################################

resource "azurerm_user_assigned_identity" "this" {
  name                = "${var.name_prefix}-identity"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = local.common_tags
}

########################################
# Role Assignments
########################################

resource "azurerm_role_assignment" "this" {
  for_each = { for idx, ra in var.role_assignments : "${ra.role_definition_name}-${idx}" => ra }

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  principal_id         = azurerm_user_assigned_identity.this.principal_id
}
