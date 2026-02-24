output "server_id" {
  description = "Resource ID of the SQL Server."
  value       = azurerm_mssql_server.this.id
}

output "server_name" {
  description = "Name of the SQL Server."
  value       = azurerm_mssql_server.this.name
}

output "server_fqdn" {
  description = "Fully qualified domain name of the SQL Server (e.g., 'myapp-prod-sqlsrv.database.windows.net'). Use as the connection host."
  value       = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "database_id" {
  description = "Resource ID of the SQL Database."
  value       = azurerm_mssql_database.this.id
}

output "database_name" {
  description = "Name of the SQL Database."
  value       = azurerm_mssql_database.this.name
}

output "connection_string" {
  description = "ADO.NET connection string (without credentials). Append ';User ID=<user>;Password=<pass>' or use managed identity."
  value       = "Server=tcp:${azurerm_mssql_server.this.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.this.name};Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
}

output "private_endpoint_id" {
  description = "Resource ID of the SQL Server private endpoint. Null if no private endpoint was created."
  value       = try(azurerm_private_endpoint.this[0].id, null)
}

output "private_endpoint_ip" {
  description = "Private IP address of the SQL Server private endpoint."
  value       = try(azurerm_private_endpoint.this[0].private_service_connection[0].private_ip_address, null)
}
