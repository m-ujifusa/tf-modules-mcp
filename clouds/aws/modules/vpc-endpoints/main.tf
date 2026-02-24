########################################
# VPC Endpoints Module
########################################
#
# Approximate monthly costs (us-east-1):
#   Gateway endpoints (S3, DynamoDB):   $0.00  (free)
#   Interface endpoint (per endpoint):  ~$7.20/mo (1 AZ) to ~$21.60/mo (3 AZs)
#   Data processed:                     $0.01/GB
#
# Common interface endpoints:
#   ecr.api, ecr.dkr, ec2, secretsmanager, ssm, logs, monitoring
#   kms, sts, execute-api, s3 (interface variant for PrivateLink)
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "vpc-endpoints"
  })
}

########################################
# Gateway Endpoints (S3, DynamoDB — free)
########################################

resource "aws_vpc_endpoint" "gateway" {
  for_each = toset(var.gateway_endpoints)

  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.region}.${each.value}"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = var.route_table_ids

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.value}-endpoint"
  })
}

########################################
# Interface Endpoints (PrivateLink)
########################################

resource "aws_security_group" "endpoint" {
  count = length(var.interface_endpoints) > 0 ? 1 : 0

  name        = "${var.name_prefix}-endpoint-sg"
  description = "Allow HTTPS from VPC CIDR to VPC interface endpoints"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "HTTPS from VPC"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-endpoint-sg"
  })
}

resource "aws_vpc_endpoint" "interface" {
  for_each = toset(var.interface_endpoints)

  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.region}.${each.value}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.endpoint[0].id]
  private_dns_enabled = true

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.value}-endpoint"
  })
}
