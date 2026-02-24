output "secret_id" {
  description = "ID (name) of the Secrets Manager secret."
  value       = aws_secretsmanager_secret.this.id
}

output "secret_arn" {
  description = "ARN of the Secrets Manager secret. Use in IAM policies to grant access."
  value       = aws_secretsmanager_secret.this.arn
}

output "secret_name" {
  description = "Name of the Secrets Manager secret."
  value       = aws_secretsmanager_secret.this.name
}

output "version_id" {
  description = "Version ID of the initial secret version. Null if no secret_value was provided."
  value       = length(aws_secretsmanager_secret_version.this) > 0 ? aws_secretsmanager_secret_version.this[0].version_id : null
}
