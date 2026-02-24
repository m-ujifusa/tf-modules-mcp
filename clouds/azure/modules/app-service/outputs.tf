output "app_id" {
  description = "Resource ID of the web app (Linux or Windows)."
  value       = var.os_type == "Linux" ? try(azurerm_linux_web_app.this[0].id, null) : try(azurerm_windows_web_app.this[0].id, null)
}

output "app_name" {
  description = "Name of the web app."
  value       = var.os_type == "Linux" ? try(azurerm_linux_web_app.this[0].name, null) : try(azurerm_windows_web_app.this[0].name, null)
}

output "default_hostname" {
  description = "Default hostname of the web app (e.g., '<name>-app.azurewebsites.net')."
  value       = var.os_type == "Linux" ? try(azurerm_linux_web_app.this[0].default_hostname, null) : try(azurerm_windows_web_app.this[0].default_hostname, null)
}

output "plan_id" {
  description = "Resource ID of the App Service Plan."
  value       = azurerm_service_plan.this.id
}

output "principal_id" {
  description = "System-assigned managed identity principal ID. Use for role assignments to Key Vault, Storage, etc."
  value       = var.os_type == "Linux" ? try(azurerm_linux_web_app.this[0].identity[0].principal_id, null) : try(azurerm_windows_web_app.this[0].identity[0].principal_id, null)
}
