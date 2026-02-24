output "account_id" {
  description = "Resource ID of the Cosmos DB account."
  value       = azurerm_cosmosdb_account.this.id
}

output "account_name" {
  description = "Name of the Cosmos DB account."
  value       = azurerm_cosmosdb_account.this.name
}

output "endpoint" {
  description = "NoSQL document endpoint URL (e.g., 'https://myapp-prod-cosmos.documents.azure.com:443/'). Use as the account endpoint in SDK configuration."
  value       = azurerm_cosmosdb_account.this.endpoint
}

output "primary_key" {
  description = "Primary read-write key. Sensitive — prefer managed identity + RBAC (disable_local_auth = true) for production."
  value       = azurerm_cosmosdb_account.this.primary_key
  sensitive   = true
}

output "primary_readonly_key" {
  description = "Primary read-only key. Sensitive."
  value       = azurerm_cosmosdb_account.this.primary_readonly_key
  sensitive   = true
}

output "connection_strings" {
  description = "List of connection strings for the account. Sensitive."
  value       = azurerm_cosmosdb_account.this.connection_strings
  sensitive   = true
}

output "database_id" {
  description = "Resource ID of the NoSQL database. Null for non-GlobalDocumentDB API kinds."
  value       = try(azurerm_cosmosdb_sql_database.this[0].id, null)
}

output "container_ids" {
  description = "Map of container name → resource ID."
  value       = { for k, v in azurerm_cosmosdb_sql_container.this : k => v.id }
}

output "private_endpoint_id" {
  description = "Resource ID of the Cosmos DB private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.this[0].id, null)
}
