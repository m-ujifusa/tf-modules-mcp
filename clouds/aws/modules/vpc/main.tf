########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# VPC, subnets, route tables, IGW: Free
#
# NAT Gateways ($0.045/hr + $0.045/GB processed):
#   No NAT:          $0/mo        -- testing, public-only workloads
#   Single NAT:     ~$36/mo fixed -- dev/staging, side projects, cost-conscious
#   2-AZ NAT:       ~$72/mo fixed -- small production, startups, most workloads
#   3-AZ NAT:      ~$108/mo fixed -- large company production, strict HA requirements
#
# Public IPv4 addresses ($0.005/hr per IP, since Feb 2024):
#   Per NAT Gateway EIP: ~$3.60/mo
#   1 NAT = $3.60 | 2 NAT = $7.20 | 3 NAT = $10.80
#
# VPC Flow Logs (CloudWatch):
#   Ingestion: ~$0.50/GB
#   Storage: ~$0.03/GB/mo
#   Typical small env: $5-15/mo | Production: $20-100+/mo depending on traffic
#
# Cross-AZ data transfer (relevant with single NAT):
#   $0.01/GB each direction -- adds up fast with chatty services
#

locals {
  # Number of NAT Gateways to create
  nat_gateway_count = var.enable_nat_gateway ? (var.single_nat_gateway ? 1 : length(var.azs)) : 0

  # Common tags applied to all resources
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "vpc"
  })
}

########################################
# VPC
########################################

resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_support   = var.enable_dns_support
  enable_dns_hostnames = var.enable_dns_hostnames

  tags = merge(local.common_tags, {
    Name = var.name_prefix
  })
}

########################################
# Internet Gateway
########################################

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-igw"
  })
}

########################################
# Public Subnets
########################################

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = var.map_public_ip_on_launch

  tags = merge(local.common_tags, {
    Name                     = "${var.name_prefix}-public-${var.azs[count.index]}"
    Tier                     = "public"
    "kubernetes.io/role/elb" = "1" # Required for EKS public load balancers
  })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-public"
  })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

########################################
# NAT Gateways (0, 1, or 1 per AZ)
########################################
#
# NAT Gateway placement strategy:
#
# Option 1: No NAT (enable_nat_gateway = false)
#   - Private subnets have no internet access
#   - Use for: testing, air-gapped workloads, or when all traffic goes through VPC endpoints
#
# Option 2: Single NAT (enable_nat_gateway = true, single_nat_gateway = true)
#   - One NAT in the first AZ, all private subnets route through it
#   - Pro: cheapest option (~$36/mo)
#   - Con: single point of failure, cross-AZ data transfer costs ($0.01/GB)
#   - Use for: dev, staging, side projects, non-critical workloads
#
# Option 3: One NAT per AZ (enable_nat_gateway = true, single_nat_gateway = false)
#   - Each AZ gets its own NAT gateway and routes through it
#   - With 2 AZs (~$72/mo): good balance of HA and cost for most production workloads
#   - With 3 AZs (~$108/mo): maximum redundancy, only justified at large company scale
#     where you need to survive an entire AZ failure with zero cross-AZ dependency
#   - Pro: no cross-AZ traffic, survives AZ failure
#   - Con: costs scale linearly per AZ

resource "aws_eip" "nat" {
  count  = local.nat_gateway_count
  domain = "vpc"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nat-${var.azs[count.index]}"
  })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  count = local.nat_gateway_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nat-${var.azs[count.index]}"
  })

  depends_on = [aws_internet_gateway.this]
}

########################################
# Private Subnets
########################################

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(local.common_tags, {
    Name                              = "${var.name_prefix}-private-${var.azs[count.index]}"
    Tier                              = "private"
    "kubernetes.io/role/internal-elb" = "1" # Required for EKS internal load balancers
  })
}

# When single_nat_gateway = true, all private subnets share one route table.
# When single_nat_gateway = false, each AZ gets its own route table pointing
# to the NAT in that AZ, avoiding cross-AZ data transfer.

resource "aws_route_table" "private" {
  count = length(var.private_subnet_cidrs) > 0 ? (var.single_nat_gateway ? 1 : length(var.private_subnet_cidrs)) : 0

  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = var.single_nat_gateway ? "${var.name_prefix}-private" : "${var.name_prefix}-private-${var.azs[count.index]}"
  })
}

resource "aws_route" "private_nat" {
  count = var.enable_nat_gateway && length(var.private_subnet_cidrs) > 0 ? (var.single_nat_gateway ? 1 : length(var.private_subnet_cidrs)) : 0

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = var.single_nat_gateway ? aws_nat_gateway.this[0].id : aws_nat_gateway.this[count.index].id
}

resource "aws_route_table_association" "private" {
  count = length(var.private_subnet_cidrs)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = var.single_nat_gateway ? aws_route_table.private[0].id : aws_route_table.private[count.index].id
}

########################################
# Database Subnets (isolated -- no internet)
########################################

resource "aws_subnet" "database" {
  count = length(var.database_subnet_cidrs)

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.database_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-database-${var.azs[count.index]}"
    Tier = "database"
  })
}

resource "aws_route_table" "database" {
  count = length(var.database_subnet_cidrs) > 0 ? 1 : 0

  vpc_id = aws_vpc.this.id

  # No routes to internet -- these subnets are fully isolated.
  # Resources here can only communicate within the VPC or via VPC endpoints.

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-database"
  })
}

resource "aws_route_table_association" "database" {
  count = length(var.database_subnet_cidrs)

  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database[0].id
}

# DB subnet group for RDS/ElastiCache -- only created when database subnets exist
resource "aws_db_subnet_group" "this" {
  count = length(var.database_subnet_cidrs) > 0 ? 1 : 0

  name        = "${var.name_prefix}-db"
  description = "Database subnet group for ${var.name_prefix}"
  subnet_ids  = aws_subnet.database[*].id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-db"
  })
}

########################################
# Default Security Group -- locked down
########################################
# AWS creates a default SG that allows all traffic between members.
# We adopt it and remove all rules to enforce explicit SG creation.

resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-default-DO-NOT-USE"
  })
}

########################################
# Default Network ACL
########################################
# Adopt the default NACL to manage it. We keep default allow-all rules
# since we rely on security groups for access control (defense in depth
# is handled at the SG layer, NACLs are stateless and harder to manage).

resource "aws_default_network_acl" "this" {
  default_network_acl_id = aws_vpc.this.default_network_acl_id

  ingress {
    protocol   = -1
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  egress {
    protocol   = -1
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-default"
  })

  lifecycle {
    ignore_changes = [subnet_ids]
  }
}

########################################
# VPC Flow Logs
########################################

resource "aws_flow_log" "this" {
  count = var.enable_flow_logs ? 1 : 0

  vpc_id                   = aws_vpc.this.id
  traffic_type             = var.flow_log_traffic_type
  iam_role_arn             = aws_iam_role.flow_log[0].arn
  log_destination          = aws_cloudwatch_log_group.flow_log[0].arn
  log_destination_type     = "cloud-watch-logs"
  max_aggregation_interval = 60

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-flow-log"
  })
}

resource "aws_cloudwatch_log_group" "flow_log" {
  count = var.enable_flow_logs ? 1 : 0

  name              = "/aws/vpc/flow-log/${var.name_prefix}"
  retention_in_days = var.flow_log_retention_days

  tags = local.common_tags
}

resource "aws_iam_role" "flow_log" {
  count = var.enable_flow_logs ? 1 : 0

  name = "${var.name_prefix}-vpc-flow-log"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "vpc-flow-logs.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "flow_log" {
  count = var.enable_flow_logs ? 1 : 0

  name = "vpc-flow-log"
  role = aws_iam_role.flow_log[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams",
      ]
      Effect   = "Allow"
      Resource = "*"
    }]
  })
}
