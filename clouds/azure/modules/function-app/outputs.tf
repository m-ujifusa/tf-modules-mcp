########################################
# Function App
########################################

output "function_app_id" {
  description = "ID of the Linux Function App"
  value       = azurerm_linux_function_app.this.id
}

output "function_app_name" {
  description = "Name of the Linux Function App"
  value       = azurerm_linux_function_app.this.name
}

output "default_hostname" {
  description = "Default HTTPS hostname of the Function App (e.g., myapp-prod-api-handler.azurewebsites.net)"
  value       = azurerm_linux_function_app.this.default_hostname
}

output "kind" {
  description = "Kind of the Function App (e.g., 'functionapp,linux')"
  value       = azurerm_linux_function_app.this.kind
}

########################################
# Identity
########################################

output "identity_principal_id" {
  description = "Principal ID of the function app's managed identity. Use for assigning RBAC roles (e.g., Key Vault access, Storage Blob Data Reader). Null if managed identity is disabled."
  value       = try(azurerm_linux_function_app.this.identity[0].principal_id, null)
}

output "identity_tenant_id" {
  description = "Tenant ID of the function app's managed identity. Null if managed identity is disabled."
  value       = try(azurerm_linux_function_app.this.identity[0].tenant_id, null)
}

########################################
# Application Insights
########################################

output "application_insights_instrumentation_key" {
  description = "Instrumentation key for Application Insights. Null if Application Insights is disabled."
  value       = try(azurerm_application_insights.this[0].instrumentation_key, null)
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "Connection string for Application Insights. Null if Application Insights is disabled."
  value       = try(azurerm_application_insights.this[0].connection_string, null)
  sensitive   = true
}

output "application_insights_app_id" {
  description = "App ID of the Application Insights instance. Null if Application Insights is disabled."
  value       = try(azurerm_application_insights.this[0].app_id, null)
}

########################################
# Storage Account
########################################

output "storage_account_name" {
  description = "Name of the storage account used by the function app"
  value       = azurerm_storage_account.this.name
}

output "storage_account_id" {
  description = "ID of the storage account used by the function app"
  value       = azurerm_storage_account.this.id
}

########################################
# App Service Plan
########################################

output "service_plan_id" {
  description = "ID of the App Service Plan"
  value       = azurerm_service_plan.this.id
}

output "service_plan_name" {
  description = "Name of the App Service Plan"
  value       = azurerm_service_plan.this.name
}
