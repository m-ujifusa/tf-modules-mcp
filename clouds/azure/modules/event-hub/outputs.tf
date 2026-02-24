output "namespace_id" {
  description = "Resource ID of the Event Hubs namespace."
  value       = azurerm_eventhub_namespace.this.id
}

output "namespace_name" {
  description = "Name of the Event Hubs namespace."
  value       = azurerm_eventhub_namespace.this.name
}

output "event_hub_ids" {
  description = "Map of event hub name to resource ID for all created event hubs."
  value       = { for name, hub in azurerm_eventhub.this : name => hub.id }
}

output "authorization_rule_ids" {
  description = "Map of authorization rule name to resource ID."
  value       = { for name, rule in azurerm_eventhub_namespace_authorization_rule.this : name => rule.id }
}

output "connection_strings" {
  description = "Map of authorization rule name to its primary connection string. Sensitive — use managed identity access (RBAC) where possible."
  sensitive   = true
  value       = { for name, rule in azurerm_eventhub_namespace_authorization_rule.this : name => rule.primary_connection_string }
}
