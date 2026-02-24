output "state_machine_arn" {
  description = "ARN of the Step Functions state machine. Use as an EventBridge target or for direct execution via SDK."
  value       = aws_sfn_state_machine.this.arn
}

output "state_machine_name" {
  description = "Name of the Step Functions state machine."
  value       = aws_sfn_state_machine.this.name
}

output "state_machine_id" {
  description = "ID of the Step Functions state machine (same as ARN)."
  value       = aws_sfn_state_machine.this.id
}

output "role_arn" {
  description = "ARN of the IAM execution role attached to the state machine."
  value       = aws_iam_role.this.arn
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group. Null if create_log_group=false and no log_group_arn was provided."
  value       = local.resolved_log_group_arn
}
