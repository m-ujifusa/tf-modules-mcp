output "alarm_arns" {
  description = "Map of alarm name → ARN."
  value       = { for k, v in aws_cloudwatch_metric_alarm.this : k => v.arn }
}

output "sns_topic_arn" {
  description = "ARN of the alarm notifications SNS topic (if created)."
  value       = var.create_sns_topic ? aws_sns_topic.alarms[0].arn : null
}

output "composite_alarm_arns" {
  description = "Map of composite alarm name → ARN."
  value       = { for k, v in aws_cloudwatch_composite_alarm.this : k => v.arn }
}
