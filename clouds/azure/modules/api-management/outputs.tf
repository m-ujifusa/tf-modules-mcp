output "apim_id" {
  description = "Resource ID of the API Management service."
  value       = azurerm_api_management.this.id
}

output "apim_name" {
  description = "Name of the API Management service."
  value       = azurerm_api_management.this.name
}

output "gateway_url" {
  description = "URL of the APIM gateway (e.g., 'https://myapp-prod-apim.azure-api.net'). Use this as the base URL for API consumers."
  value       = azurerm_api_management.this.gateway_url
}

output "portal_url" {
  description = "URL of the developer portal."
  value       = azurerm_api_management.this.developer_portal_url
}

output "management_api_url" {
  description = "URL of the APIM management API."
  value       = azurerm_api_management.this.management_api_url
}

output "private_ip_addresses" {
  description = "Private IP addresses of the APIM service when VNet-injected."
  value       = azurerm_api_management.this.private_ip_addresses
}

output "principal_id" {
  description = "Object ID of the system-assigned managed identity. Use to assign Key Vault access roles."
  value       = azurerm_api_management.this.identity[0].principal_id
}

output "api_ids" {
  description = "Map of API name → resource ID."
  value       = { for k, v in azurerm_api_management_api.this : k => v.id }
}

output "product_ids" {
  description = "Map of product_id → resource ID."
  value       = { for k, v in azurerm_api_management_product.this : k => v.id }
}
