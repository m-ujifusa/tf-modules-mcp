########################################
# VPC
########################################

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

########################################
# Subnets
########################################

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "List of database (isolated) subnet IDs"
  value       = aws_subnet.database[*].id
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks"
  value       = aws_subnet.public[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks"
  value       = aws_subnet.private[*].cidr_block
}

output "database_subnet_cidrs" {
  description = "List of database subnet CIDR blocks"
  value       = aws_subnet.database[*].cidr_block
}

########################################
# Database
########################################

output "db_subnet_group_name" {
  description = "Name of the DB subnet group (for RDS/ElastiCache). Null if no database subnets."
  value       = try(aws_db_subnet_group.this[0].name, null)
}

########################################
# Route Tables
########################################

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "List of private route table IDs (one if single NAT, one per AZ otherwise)"
  value       = aws_route_table.private[*].id
}

output "database_route_table_id" {
  description = "ID of the database route table. Null if no database subnets."
  value       = try(aws_route_table.database[0].id, null)
}

########################################
# NAT Gateways
########################################

output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = aws_nat_gateway.this[*].id
}

output "nat_public_ips" {
  description = "List of NAT Gateway public Elastic IP addresses"
  value       = aws_eip.nat[*].public_ip
}

########################################
# Internet Gateway
########################################

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.this.id
}

########################################
# Flow Logs
########################################

output "flow_log_id" {
  description = "ID of the VPC Flow Log. Null if flow logs are disabled."
  value       = try(aws_flow_log.this[0].id, null)
}

output "flow_log_cloudwatch_log_group" {
  description = "Name of the CloudWatch Log Group for flow logs. Null if disabled."
  value       = try(aws_cloudwatch_log_group.flow_log[0].name, null)
}

########################################
# Availability Zones
########################################

output "azs" {
  description = "List of availability zones used"
  value       = var.azs
}
