output "api_id" {
  description = "ID of the REST API."
  value       = aws_api_gateway_rest_api.this.id
}

output "api_arn" {
  description = "ARN of the REST API."
  value       = aws_api_gateway_rest_api.this.arn
}

output "invoke_url" {
  description = "URL to invoke the API (e.g., 'https://{id}.execute-api.{region}.amazonaws.com/{stage}')."
  value       = aws_api_gateway_stage.this.invoke_url
}

output "execution_arn" {
  description = "Execution ARN of the stage. Use as source_arn in Lambda permission policies."
  value       = aws_api_gateway_stage.this.execution_arn
}

output "stage_name" {
  description = "Name of the deployed stage."
  value       = aws_api_gateway_stage.this.stage_name
}

output "custom_domain_cloudfront_domain" {
  description = "CloudFront domain name for the custom domain (EDGE endpoint) or regional endpoint."
  value       = var.domain_name != null ? aws_api_gateway_domain_name.this[0].cloudfront_domain_name : null
}

output "custom_domain_regional_hostname" {
  description = "Regional hostname for the custom domain. Use for Route 53 alias records."
  value       = var.domain_name != null ? aws_api_gateway_domain_name.this[0].regional_domain_name : null
}
