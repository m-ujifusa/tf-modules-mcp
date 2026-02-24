output "domain_id" {
  description = "ID of the OpenSearch domain."
  value       = aws_opensearch_domain.this.domain_id
}

output "domain_arn" {
  description = "ARN of the OpenSearch domain. Use in IAM policies."
  value       = aws_opensearch_domain.this.arn
}

output "endpoint" {
  description = "HTTPS endpoint for the OpenSearch domain. Use in application configuration."
  value       = aws_opensearch_domain.this.endpoint
}

output "kibana_endpoint" {
  description = "HTTPS endpoint for OpenSearch Dashboards (formerly Kibana)."
  value       = aws_opensearch_domain.this.kibana_endpoint
}

output "domain_name" {
  description = "Name of the OpenSearch domain."
  value       = aws_opensearch_domain.this.domain_name
}
