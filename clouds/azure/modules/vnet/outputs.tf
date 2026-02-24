########################################
# VNet
########################################

output "vnet_id" {
  description = "ID of the Virtual Network"
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Name of the Virtual Network"
  value       = azurerm_virtual_network.this.name
}

output "vnet_address_space" {
  description = "Address space of the Virtual Network"
  value       = azurerm_virtual_network.this.address_space
}

########################################
# Subnets
########################################

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = azurerm_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = azurerm_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "List of database (isolated) subnet IDs"
  value       = azurerm_subnet.database[*].id
}

output "public_subnet_names" {
  description = "List of public subnet names"
  value       = azurerm_subnet.public[*].name
}

output "private_subnet_names" {
  description = "List of private subnet names"
  value       = azurerm_subnet.private[*].name
}

output "database_subnet_names" {
  description = "List of database subnet names"
  value       = azurerm_subnet.database[*].name
}

output "public_subnet_prefixes" {
  description = "List of public subnet address prefixes"
  value       = [for s in azurerm_subnet.public : s.address_prefixes[0]]
}

output "private_subnet_prefixes" {
  description = "List of private subnet address prefixes"
  value       = [for s in azurerm_subnet.private : s.address_prefixes[0]]
}

output "database_subnet_prefixes" {
  description = "List of database subnet address prefixes"
  value       = [for s in azurerm_subnet.database : s.address_prefixes[0]]
}

########################################
# NSGs
########################################

output "public_nsg_id" {
  description = "ID of the public subnet NSG. Null if no public subnets."
  value       = try(azurerm_network_security_group.public[0].id, null)
}

output "private_nsg_id" {
  description = "ID of the private subnet NSG. Null if no private subnets."
  value       = try(azurerm_network_security_group.private[0].id, null)
}

output "database_nsg_id" {
  description = "ID of the database subnet NSG. Null if no database subnets."
  value       = try(azurerm_network_security_group.database[0].id, null)
}

########################################
# NAT Gateway
########################################

output "nat_gateway_id" {
  description = "ID of the NAT Gateway. Null if NAT is disabled."
  value       = try(azurerm_nat_gateway.this[0].id, null)
}

output "nat_public_ip" {
  description = "Public IP address of the NAT Gateway. Null if NAT is disabled."
  value       = try(azurerm_public_ip.nat[0].ip_address, null)
}
