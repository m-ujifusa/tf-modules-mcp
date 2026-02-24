########################################
# Cluster
########################################

output "cluster_id" {
  description = "ID of the ECS cluster"
  value       = aws_ecs_cluster.this.id
}

output "cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.this.arn
}

output "cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.this.name
}

########################################
# Capacity Providers
########################################

output "ec2_capacity_provider_names" {
  description = "Map of EC2 capacity provider names, keyed by the short name from var.ec2_capacity_providers"
  value       = { for k, v in aws_ecs_capacity_provider.ec2 : k => v.name }
}

########################################
# Service Connect
########################################

output "service_connect_namespace_arn" {
  description = "ARN of the Cloud Map namespace for Service Connect. Null if Service Connect is disabled."
  value       = try(aws_service_discovery_http_namespace.this[0].arn, null)
}

output "service_connect_namespace_id" {
  description = "ID of the Cloud Map namespace for Service Connect. Null if Service Connect is disabled."
  value       = try(aws_service_discovery_http_namespace.this[0].id, null)
}

########################################
# Logging
########################################

output "execute_command_log_group_name" {
  description = "Name of the CloudWatch Log Group for ECS Exec audit logs. Null if exec logging is disabled."
  value       = try(aws_cloudwatch_log_group.execute_command[0].name, null)
}
