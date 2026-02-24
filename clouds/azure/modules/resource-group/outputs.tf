output "resource_group_name" {
  description = "Name of the resource group. Pass to resource_group_name in downstream modules."
  value       = azurerm_resource_group.this.name
}

output "resource_group_id" {
  description = "Full resource ID of the resource group."
  value       = azurerm_resource_group.this.id
}

output "location" {
  description = "Azure region of the resource group. Pass to location in downstream modules."
  value       = azurerm_resource_group.this.location
}

output "lock_id" {
  description = "ID of the management lock. Null if no lock is configured."
  value       = try(azurerm_management_lock.this[0].id, null)
}
