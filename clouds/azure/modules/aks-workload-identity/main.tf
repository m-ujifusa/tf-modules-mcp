########################################
# Estimated Monthly Costs (East US)
########################################
#
# User-Assigned Managed Identity:    Free
# Federated Identity Credential:     Free
# Role Assignments (Azure RBAC):     Free
#
# Total: $0/mo (all configurations)
#
# This module creates zero-cost identity resources. The workloads
# that USE the identity will have their own costs (e.g., DNS queries,
# storage operations), but the identity plumbing itself is free.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "aks-workload-identity"
  })
}

########################################
# User-Assigned Managed Identity
########################################
# The Azure equivalent of an IAM role in AWS. Kubernetes service
# accounts federate to this identity via OIDC to access Azure
# resources without storing credentials.

resource "azurerm_user_assigned_identity" "this" {
  name                = "${var.name_prefix}-${var.identity_name}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = merge(local.common_tags, {
    Name            = "${var.name_prefix}-${var.identity_name}"
    KubernetesUsage = var.identity_name
    ServiceAccount  = "${var.namespace}/${var.service_account_name}"
  })
}

########################################
# Federated Identity Credential
########################################
# Links the Kubernetes service account to the Azure managed identity
# via OIDC federation. This is the Azure equivalent of the
# eks.amazonaws.com/role-arn annotation + OIDC provider trust in AWS.
#
# When a pod with the matching service account requests a token,
# Azure AD validates the OIDC token from AKS and issues an
# Azure AD token scoped to the managed identity.

resource "azurerm_federated_identity_credential" "this" {
  name                = "${var.name_prefix}-${var.identity_name}"
  resource_group_name = var.resource_group_name

  parent_id = azurerm_user_assigned_identity.this.id
  audience  = ["api://AzureADTokenExchange"]
  issuer    = var.oidc_issuer_url
  subject   = "system:serviceaccount:${var.namespace}:${var.service_account_name}"
}

########################################
# Role Assignments
########################################
# Optional Azure RBAC role assignments for the managed identity.
# Equivalent to attaching IAM policies to an IAM role in AWS.
#
# Each entry maps a logical name (e.g., "dns") to a scope + role.
# The identity is granted the specified role at the specified scope.

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  principal_id         = azurerm_user_assigned_identity.this.principal_id
  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
}
