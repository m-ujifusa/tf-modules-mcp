########################################
# Container App
########################################

output "container_app_id" {
  description = "ID of the Container App."
  value       = azurerm_container_app.this.id
}

output "container_app_name" {
  description = "Name of the Container App."
  value       = azurerm_container_app.this.name
}

output "latest_revision_name" {
  description = "Name of the latest deployed revision. Changes on each deployment when revision_mode is 'Single'."
  value       = azurerm_container_app.this.latest_revision_name
}

output "fqdn" {
  description = "Fully qualified domain name of the Container App. Null if ingress is not configured."
  value       = try(azurerm_container_app.this.ingress[0].fqdn, null)
}

output "outbound_ip_addresses" {
  description = "List of outbound IP addresses used by the Container App."
  value       = azurerm_container_app.this.outbound_ip_addresses
}

########################################
# Identity
########################################

output "identity_principal_id" {
  description = "Principal ID of the Container App's SystemAssigned managed identity. Null if managed identity is disabled or UserAssigned only."
  value       = try(azurerm_container_app.this.identity[0].principal_id, null)
}
