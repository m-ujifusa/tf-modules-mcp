output "static_web_app_id" {
  description = "Resource ID of the Static Web App."
  value       = azurerm_static_web_app.this.id
}

output "default_host_name" {
  description = "Default hostname of the Static Web App (e.g., '<random>.azurestaticapps.net')."
  value       = azurerm_static_web_app.this.default_host_name
}

output "api_key" {
  description = "Deployment API key for the Static Web App. Used by CI/CD pipelines to deploy content. Keep this secret."
  sensitive   = true
  value       = azurerm_static_web_app.this.api_key
}

output "identity_principal_id" {
  description = "System-assigned managed identity principal ID. Available when identity is configured; null otherwise."
  value       = try(azurerm_static_web_app.this.identity[0].principal_id, null)
}
