output "api_id" {
  description = "ID of the HTTP API."
  value       = aws_apigatewayv2_api.this.id
}

output "api_endpoint" {
  description = "Default endpoint URL (e.g., 'https://{id}.execute-api.{region}.amazonaws.com')."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "invoke_url" {
  description = "Full invocation URL including stage name."
  value       = aws_apigatewayv2_stage.this.invoke_url
}

output "execution_arn" {
  description = "Execution ARN of the stage. Use as source_arn in Lambda permission policies."
  value       = aws_apigatewayv2_stage.this.execution_arn
}

output "custom_domain_target" {
  description = "Regional hostname of the custom domain. Use for Route 53 alias records."
  value       = var.domain_name != null ? aws_apigatewayv2_domain_name.this[0].domain_name_configuration[0].target_domain_name : null
}

output "custom_domain_hosted_zone_id" {
  description = "Hosted zone ID for the custom domain. Use for Route 53 alias records."
  value       = var.domain_name != null ? aws_apigatewayv2_domain_name.this[0].domain_name_configuration[0].hosted_zone_id : null
}
