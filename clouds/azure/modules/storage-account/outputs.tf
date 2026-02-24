output "storage_account_id" {
  description = "Resource ID of the storage account."
  value       = azurerm_storage_account.this.id
}

output "storage_account_name" {
  description = "Name of the storage account (globally unique, alphanumeric)."
  value       = azurerm_storage_account.this.name
}

output "primary_blob_endpoint" {
  description = "Primary blob service endpoint URL (e.g., 'https://myappsa.blob.core.windows.net/')."
  value       = azurerm_storage_account.this.primary_blob_endpoint
}

output "primary_connection_string" {
  description = "Primary connection string for the storage account. Sensitive — use only when shared access keys are required."
  value       = azurerm_storage_account.this.primary_connection_string
  sensitive   = true
}

output "primary_access_key" {
  description = "Primary access key. Sensitive — prefer managed identity + RBAC over key-based access."
  value       = azurerm_storage_account.this.primary_access_key
  sensitive   = true
}

output "container_names" {
  description = "List of created container names."
  value       = [for c in azurerm_storage_container.this : c.name]
}

output "private_endpoint_id" {
  description = "Resource ID of the blob private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.blob[0].id, null)
}

output "private_endpoint_ip" {
  description = "Private IP address of the blob private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.blob[0].private_service_connection[0].private_ip_address, null)
}
