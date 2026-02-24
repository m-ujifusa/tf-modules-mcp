output "tgw_id" {
  description = "ID of the Transit Gateway."
  value       = aws_ec2_transit_gateway.this.id
}

output "tgw_arn" {
  description = "ARN of the Transit Gateway."
  value       = aws_ec2_transit_gateway.this.arn
}

output "vpc_attachment_ids" {
  description = "Map of attachment name → attachment ID."
  value       = { for k, v in aws_ec2_transit_gateway_vpc_attachment.this : k => v.id }
}

output "route_table_ids" {
  description = "Map of route table name → route table ID."
  value       = { for k, v in aws_ec2_transit_gateway_route_table.this : k => v.id }
}

output "default_route_table_id" {
  description = "ID of the TGW default route table."
  value       = aws_ec2_transit_gateway.this.association_default_route_table_id
}

output "ram_share_arn" {
  description = "ARN of the RAM resource share (if created)."
  value       = length(aws_ram_resource_share.this) > 0 ? aws_ram_resource_share.this[0].arn : null
}
