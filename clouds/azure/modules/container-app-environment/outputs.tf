########################################
# Container App Environment
########################################

output "environment_id" {
  description = "ID of the Container App Environment. Used as container_app_environment_id in the container-app module."
  value       = azurerm_container_app_environment.this.id
}

output "environment_name" {
  description = "Name of the Container App Environment."
  value       = azurerm_container_app_environment.this.name
}

output "default_domain" {
  description = "Default domain of the Container App Environment. Container Apps get FQDNs like '<app-name>.<default-domain>'."
  value       = azurerm_container_app_environment.this.default_domain
}

output "static_ip_address" {
  description = "Static IP address of the Container App Environment. Null for consumption-only environments without VNet integration."
  value       = azurerm_container_app_environment.this.static_ip_address
}

########################################
# Log Analytics
########################################

output "log_analytics_workspace_id" {
  description = "ID of the Log Analytics workspace used by this environment. Either the one created by this module or the externally provided one."
  value       = local.log_analytics_workspace_id
}
