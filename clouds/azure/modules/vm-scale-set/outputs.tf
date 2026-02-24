########################################
# Virtual Machine Scale Set
########################################

output "vmss_id" {
  description = "ID of the Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.this.id
}

output "vmss_name" {
  description = "Name of the Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.this.name
}

########################################
# Identity
########################################

output "vmss_identity_principal_id" {
  description = "Principal ID of the system-assigned managed identity. Use for granting access to Key Vault, Storage, etc. Null if managed identity is disabled."
  value       = var.enable_managed_identity ? azurerm_linux_virtual_machine_scale_set.this.identity[0].principal_id : null
}

########################################
# Security
########################################

output "nsg_id" {
  description = "ID of the instance NSG. Use to create additional inbound rules from other resources (e.g., Application Gateway)."
  value       = azurerm_network_security_group.instance.id
}
