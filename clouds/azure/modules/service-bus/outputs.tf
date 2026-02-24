output "namespace_id" {
  description = "Resource ID of the Service Bus namespace."
  value       = azurerm_servicebus_namespace.this.id
}

output "namespace_name" {
  description = "Name of the Service Bus namespace."
  value       = azurerm_servicebus_namespace.this.name
}

output "endpoint" {
  description = "Endpoint URI of the Service Bus namespace (e.g., 'sb://<name>-sb.servicebus.windows.net/')."
  value       = "sb://${azurerm_servicebus_namespace.this.name}.servicebus.windows.net/"
}

output "queue_ids" {
  description = "Map of queue name to resource ID for all created queues."
  value       = { for name, q in azurerm_servicebus_queue.this : name => q.id }
}

output "topic_ids" {
  description = "Map of topic name to resource ID for all created topics."
  value       = { for name, t in azurerm_servicebus_topic.this : name => t.id }
}
