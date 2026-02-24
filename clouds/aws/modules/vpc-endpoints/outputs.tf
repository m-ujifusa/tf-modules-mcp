output "gateway_endpoint_ids" {
  description = "Map of service name → gateway endpoint ID."
  value       = { for k, v in aws_vpc_endpoint.gateway : k => v.id }
}

output "interface_endpoint_ids" {
  description = "Map of service name → interface endpoint ID."
  value       = { for k, v in aws_vpc_endpoint.interface : k => v.id }
}

output "endpoint_security_group_id" {
  description = "ID of the security group attached to interface endpoints."
  value       = length(aws_security_group.endpoint) > 0 ? aws_security_group.endpoint[0].id : null
}
