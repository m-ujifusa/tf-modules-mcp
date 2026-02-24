output "identity_id" {
  description = "Resource ID of the user-assigned managed identity."
  value       = azurerm_user_assigned_identity.this.id
}

output "principal_id" {
  description = "Service principal (object) ID of the managed identity. Use for role assignments."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "client_id" {
  description = "Client ID (application ID) of the managed identity. Use in application configuration for federated credentials."
  value       = azurerm_user_assigned_identity.this.client_id
}

output "tenant_id" {
  description = "Tenant ID of the managed identity."
  value       = azurerm_user_assigned_identity.this.tenant_id
}
