output "key_vault_id" {
  description = "Resource ID of the Key Vault."
  value       = azurerm_key_vault.this.id
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "URI of the Key Vault (e.g., 'https://myapp-prod-kv.vault.azure.net/'). Use as the vault_uri in application configuration."
  value       = azurerm_key_vault.this.vault_uri
}

output "private_endpoint_id" {
  description = "Resource ID of the private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.this[0].id, null)
}

output "private_endpoint_ip" {
  description = "Private IP address of the Key Vault private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.this[0].private_service_connection[0].private_ip_address, null)
}
