output "db_instance_id" {
  description = "RDS instance identifier."
  value       = aws_db_instance.this.id
}

output "db_instance_arn" {
  description = "ARN of the RDS instance."
  value       = aws_db_instance.this.arn
}

output "db_endpoint" {
  description = "Connection endpoint (host:port) for the primary instance."
  value       = aws_db_instance.this.endpoint
}

output "db_host" {
  description = "Hostname of the primary instance."
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "Port the database is listening on (5432)."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Name of the initial database."
  value       = aws_db_instance.this.db_name
}

output "db_username" {
  description = "Master username."
  value       = aws_db_instance.this.username
  sensitive   = true
}
