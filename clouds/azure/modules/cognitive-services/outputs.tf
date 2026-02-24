output "account_id" {
  description = "Resource ID of the Cognitive Services account."
  value       = azurerm_cognitive_account.this.id
}

output "account_name" {
  description = "Name of the Cognitive Services account."
  value       = azurerm_cognitive_account.this.name
}

output "endpoint" {
  description = "Endpoint URL for the Cognitive Services account (e.g., 'https://myapp-prod-openai.openai.azure.com/' for OpenAI)."
  value       = azurerm_cognitive_account.this.endpoint
}

output "primary_access_key" {
  description = "Primary API access key. Only available when local_auth_enabled = true. Prefer managed identity access via RBAC for production."
  sensitive   = true
  value       = azurerm_cognitive_account.this.primary_access_key
}

output "secondary_access_key" {
  description = "Secondary API access key for key rotation. Only available when local_auth_enabled = true."
  sensitive   = true
  value       = azurerm_cognitive_account.this.secondary_access_key
}

output "principal_id" {
  description = "System-assigned managed identity principal ID. Grant this ID roles like 'Cognitive Services User' or 'Key Vault Crypto User' for downstream integrations."
  value       = azurerm_cognitive_account.this.identity[0].principal_id
}
