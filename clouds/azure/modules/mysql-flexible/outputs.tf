output "server_id" {
  description = "Resource ID of the MySQL Flexible Server."
  value       = azurerm_mysql_flexible_server.this.id
}

output "server_name" {
  description = "Name of the MySQL Flexible Server."
  value       = azurerm_mysql_flexible_server.this.name
}

output "fqdn" {
  description = "Fully qualified domain name of the MySQL server (e.g., '<name>-mysql.mysql.database.azure.com')."
  value       = azurerm_mysql_flexible_server.this.fqdn
}

output "administrator_login" {
  description = "Administrator login name for the MySQL server."
  value       = azurerm_mysql_flexible_server.this.administrator_login
}
