output "redis_id" {
  description = "Resource ID of the Redis cache."
  value       = azurerm_redis_cache.this.id
}

output "redis_name" {
  description = "Name of the Redis cache."
  value       = azurerm_redis_cache.this.name
}

output "hostname" {
  description = "Hostname of the Redis cache (e.g., 'myapp-prod-redis.redis.cache.windows.net'). Use as the connection host."
  value       = azurerm_redis_cache.this.hostname
}

output "ssl_port" {
  description = "SSL port for Redis connections (always 6380)."
  value       = azurerm_redis_cache.this.ssl_port
}

output "primary_access_key" {
  description = "Primary access key for the Redis cache. Sensitive — prefer managed identity where possible."
  value       = azurerm_redis_cache.this.primary_access_key
  sensitive   = true
}

output "primary_connection_string" {
  description = "Primary connection string (host:port,password=...,ssl=True). Sensitive."
  value       = azurerm_redis_cache.this.primary_connection_string
  sensitive   = true
}

output "private_endpoint_id" {
  description = "Resource ID of the Redis private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.this[0].id, null)
}

output "private_endpoint_ip" {
  description = "Private IP address of the Redis private endpoint."
  value       = try(azurerm_private_endpoint.this[0].private_service_connection[0].private_ip_address, null)
}
