output "gateway_id" {
  description = "Resource ID of the Application Gateway."
  value       = azurerm_application_gateway.this.id
}

output "gateway_name" {
  description = "Name of the Application Gateway."
  value       = azurerm_application_gateway.this.name
}

output "public_ip_id" {
  description = "Resource ID of the gateway's public IP address."
  value       = azurerm_public_ip.this.id
}

output "public_ip_address" {
  description = "Public IP address of the Application Gateway."
  value       = azurerm_public_ip.this.ip_address
}

output "private_ip_address" {
  description = "Private IP address of the Application Gateway. Null if no private frontend was configured."
  value       = var.private_ip_address
}

output "backend_address_pool_ids" {
  description = "Map of backend pool name → ID."
  value = {
    for pool in azurerm_application_gateway.this.backend_address_pool :
    pool.name => pool.id
  }
}
