########################################
# Service
########################################

output "service_id" {
  description = "ID of the ECS service"
  value       = aws_ecs_service.this.id
}

output "service_arn" {
  description = "ARN of the ECS service"
  value       = aws_ecs_service.this.id
}

output "service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.this.name
}

########################################
# Task Definition
########################################

output "task_definition_arn" {
  description = "ARN of the task definition (includes revision number)"
  value       = aws_ecs_task_definition.this.arn
}

output "task_definition_family" {
  description = "Family of the task definition (without revision number)"
  value       = aws_ecs_task_definition.this.family
}

output "task_definition_revision" {
  description = "Revision number of the task definition"
  value       = aws_ecs_task_definition.this.revision
}

########################################
# IAM
########################################

output "execution_role_arn" {
  description = "ARN of the task execution IAM role (used by ECS agent for pulling images and pushing logs)"
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "ARN of the task IAM role (used by application code for AWS API calls)"
  value       = aws_iam_role.task.arn
}

########################################
# Security
########################################

output "security_group_id" {
  description = "ID of the security group attached to the ECS tasks"
  value       = aws_security_group.this.id
}

########################################
# Logging
########################################

output "log_group_name" {
  description = "Name of the CloudWatch Log Group for container logs"
  value       = aws_cloudwatch_log_group.this.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch Log Group for container logs"
  value       = aws_cloudwatch_log_group.this.arn
}
