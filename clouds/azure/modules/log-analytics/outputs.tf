output "workspace_id" {
  description = "Resource ID of the Log Analytics workspace. Pass to log_analytics_workspace_id in other modules."
  value       = azurerm_log_analytics_workspace.this.id
}

output "workspace_name" {
  description = "Name of the Log Analytics workspace."
  value       = azurerm_log_analytics_workspace.this.name
}

output "workspace_guid" {
  description = "Workspace GUID (also called workspace_id in some APIs). Used by Azure Monitor and diagnostic settings."
  value       = azurerm_log_analytics_workspace.this.workspace_id
}

output "primary_shared_key" {
  description = "Primary shared key for agent-based log collection. Sensitive."
  value       = azurerm_log_analytics_workspace.this.primary_shared_key
  sensitive   = true
}

output "app_insights_id" {
  description = "Resource ID of the Application Insights component. Null if enable_application_insights is false."
  value       = try(azurerm_application_insights.this[0].id, null)
}

output "app_insights_instrumentation_key" {
  description = "Application Insights instrumentation key. Sensitive — prefer connection_string for newer SDKs."
  value       = try(azurerm_application_insights.this[0].instrumentation_key, null)
  sensitive   = true
}

output "app_insights_connection_string" {
  description = "Application Insights connection string. Use in APPLICATIONINSIGHTS_CONNECTION_STRING environment variable."
  value       = try(azurerm_application_insights.this[0].connection_string, null)
  sensitive   = true
}
