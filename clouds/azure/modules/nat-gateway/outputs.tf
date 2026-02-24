output "nat_gateway_id" {
  description = "Resource ID of the NAT Gateway."
  value       = azurerm_nat_gateway.this.id
}

output "nat_gateway_name" {
  description = "Name of the NAT Gateway."
  value       = azurerm_nat_gateway.this.name
}

output "public_ip_addresses" {
  description = "List of public IP addresses allocated to the NAT Gateway."
  value       = [for pip in azurerm_public_ip.this : pip.ip_address]
}
