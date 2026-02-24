########################################
# Managed Identity
########################################

output "identity_id" {
  description = "Full resource ID of the user-assigned managed identity. Use for referencing the identity in other Azure resources."
  value       = azurerm_user_assigned_identity.this.id
}

output "identity_client_id" {
  description = "Client ID of the managed identity. Set this as the 'azure.workload.identity/client-id' annotation on the Kubernetes service account."
  value       = azurerm_user_assigned_identity.this.client_id
}

output "identity_principal_id" {
  description = "Principal (object) ID of the managed identity. Used internally for role assignments. Useful for granting additional permissions outside this module."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "identity_name" {
  description = "Name of the user-assigned managed identity resource."
  value       = azurerm_user_assigned_identity.this.name
}
