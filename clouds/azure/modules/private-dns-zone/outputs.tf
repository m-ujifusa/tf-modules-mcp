output "zone_id" {
  description = "Resource ID of the private DNS zone. Required when creating private endpoint DNS configs."
  value       = azurerm_private_dns_zone.this.id
}

output "zone_name" {
  description = "Name of the private DNS zone (e.g., 'privatelink.blob.core.windows.net')."
  value       = azurerm_private_dns_zone.this.name
}

output "vnet_link_ids" {
  description = "Map of VNet link name → resource ID."
  value       = { for k, v in azurerm_private_dns_zone_virtual_network_link.this : k => v.id }
}

output "a_record_fqdns" {
  description = "Map of A record name → fully qualified domain name."
  value       = { for k, v in azurerm_private_dns_a_record.this : k => v.fqdn }
}

output "cname_record_fqdns" {
  description = "Map of CNAME record name → fully qualified domain name."
  value       = { for k, v in azurerm_private_dns_cname_record.this : k => v.fqdn }
}
