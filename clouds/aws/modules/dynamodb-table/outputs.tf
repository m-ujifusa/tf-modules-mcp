output "table_id" {
  description = "Name/ID of the DynamoDB table."
  value       = aws_dynamodb_table.this.id
}

output "table_arn" {
  description = "ARN of the DynamoDB table. Use in IAM policies."
  value       = aws_dynamodb_table.this.arn
}

output "stream_arn" {
  description = "ARN of the DynamoDB stream (if enabled). Use as Lambda event source."
  value       = aws_dynamodb_table.this.stream_arn
}

output "table_name" {
  description = "Full name of the DynamoDB table."
  value       = aws_dynamodb_table.this.name
}
