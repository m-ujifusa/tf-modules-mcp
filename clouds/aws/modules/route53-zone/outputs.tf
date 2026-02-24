output "public_zone_id" {
  description = "ID of the public hosted zone."
  value       = var.create_public_zone ? aws_route53_zone.public[0].zone_id : null
}

output "public_zone_name_servers" {
  description = "Name servers for the public hosted zone. Delegate from your registrar to these."
  value       = var.create_public_zone ? aws_route53_zone.public[0].name_servers : []
}

output "private_zone_id" {
  description = "ID of the private hosted zone."
  value       = var.create_private_zone ? aws_route53_zone.private[0].zone_id : null
}

output "public_zone_arn" {
  description = "ARN of the public hosted zone."
  value       = var.create_public_zone ? aws_route53_zone.public[0].arn : null
}

output "health_check_ids" {
  description = "Map of health check name → ID."
  value       = { for k, v in aws_route53_health_check.this : k => v.id }
}
