output "rule_arns" {
  description = "Map of rule name → ARN."
  value       = { for k, v in aws_cloudwatch_event_rule.this : k => v.arn }
}

output "event_bus_arn" {
  description = "ARN of the custom event bus (if created)."
  value       = var.create_event_bus ? aws_cloudwatch_event_bus.this[0].arn : null
}

output "event_bus_name" {
  description = "Name of the event bus used by rules."
  value       = var.create_event_bus ? aws_cloudwatch_event_bus.this[0].name : var.event_bus_name
}

output "invocation_role_arn" {
  description = "ARN of the EventBridge invocation IAM role (if created)."
  value       = var.create_invocation_role ? aws_iam_role.eventbridge[0].arn : null
}
