output "user_pool_id" {
  description = "ID of the Cognito User Pool. Use in app client configuration and API Gateway authorizers."
  value       = aws_cognito_user_pool.this.id
}

output "user_pool_arn" {
  description = "ARN of the Cognito User Pool."
  value       = aws_cognito_user_pool.this.arn
}

output "user_pool_endpoint" {
  description = "Endpoint of the Cognito User Pool. Used as the issuer URL in OIDC configurations."
  value       = aws_cognito_user_pool.this.endpoint
}

output "client_ids" {
  description = "Map of app client name to client ID."
  value       = { for name, client in aws_cognito_user_pool_client.this : name => client.id }
}

output "client_secrets" {
  description = "Map of app client name to client secret. Only populated for clients with generate_secret=true."
  value       = { for name, client in aws_cognito_user_pool_client.this : name => client.client_secret }
  sensitive   = true
}

output "domain" {
  description = "Cognito hosted UI domain. Null if no domain was configured."
  value       = length(aws_cognito_user_pool_domain.this) > 0 ? aws_cognito_user_pool_domain.this[0].domain : null
}
