output "topic_id" {
  description = "Resource ID of the custom Event Grid topic. Null if topic_type is 'system'."
  value       = try(azurerm_eventgrid_topic.this[0].id, null)
}

output "topic_endpoint" {
  description = "Endpoint URL of the custom Event Grid topic for publishing events. Null if topic_type is 'system'."
  value       = try(azurerm_eventgrid_topic.this[0].endpoint, null)
}

output "system_topic_id" {
  description = "Resource ID of the system Event Grid topic. Null if topic_type is 'custom'."
  value       = try(azurerm_eventgrid_system_topic.this[0].id, null)
}

output "subscription_ids" {
  description = "Map of subscription name to resource ID for all created event subscriptions."
  value       = { for name, sub in azurerm_eventgrid_event_subscription.this : name => sub.id }
}
