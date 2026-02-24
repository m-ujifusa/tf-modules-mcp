########################################
# Registry
########################################

output "registry_id" {
  description = "ID of the container registry"
  value       = azurerm_container_registry.this.id
}

output "registry_name" {
  description = "Name of the container registry"
  value       = azurerm_container_registry.this.name
}

output "login_server" {
  description = "Login server URL for the container registry (e.g., 'myregistry.azurecr.io'). Use with `docker login` or AKS image pull."
  value       = azurerm_container_registry.this.login_server
}

########################################
# Admin Credentials
########################################

output "admin_username" {
  description = "Admin username for the container registry. Empty string if admin is disabled. Prefer managed identity or Azure AD tokens instead."
  value       = var.admin_enabled ? azurerm_container_registry.this.admin_username : ""
  sensitive   = true
}

output "admin_password" {
  description = "Admin password for the container registry. Empty string if admin is disabled. Prefer managed identity or Azure AD tokens instead."
  value       = var.admin_enabled ? azurerm_container_registry.this.admin_password : ""
  sensitive   = true
}
