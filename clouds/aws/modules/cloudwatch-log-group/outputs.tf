output "log_group_names" {
  description = "Map of input name → created log group name."
  value       = { for k, v in aws_cloudwatch_log_group.this : k => v.name }
}

output "log_group_arns" {
  description = "Map of log group name → ARN. Use in IAM policies and subscription filters."
  value       = { for k, v in aws_cloudwatch_log_group.this : k => v.arn }
}
