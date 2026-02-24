########################################
# VPC Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, fixed costs only):
#
# | Configuration       | NAT GW   | EIPs    | Total Fixed | Use Case                                        |
# |---------------------|----------|---------|-------------|-------------------------------------------------|
# | No NAT              | $0       | $0      | ~$0/mo      | Testing, public-only workloads                  |
# | Single NAT (1 AZ)   | $32.40   | $3.60   | ~$36/mo     | Dev, staging, side projects                     |
# | Multi NAT (2 AZ)    | $64.80   | $7.20   | ~$72/mo     | Production -- startups, small-to-mid companies  |
# | Multi NAT (3 AZ)    | $97.20   | $10.80  | ~$108/mo    | Production -- large companies, strict HA only   |
#
# Variable costs on top of the above:
#   NAT data processing:  $0.045/GB through each NAT gateway
#   Cross-AZ transfer:    $0.01/GB each direction (relevant with single NAT)
#   Flow logs ingestion:  ~$0.50/GB (CloudWatch)
#   Flow logs storage:    ~$0.03/GB/mo
#

########################################
# No NAT -- $0/mo
########################################
# Private subnets have no internet access. Use for testing,
# air-gapped workloads, or when all traffic goes through VPC endpoints.

module "vpc_no_nat" {
  source = "../"

  name_prefix = "myapp-test"
  cidr_block  = "10.0.0.0/16"
  azs         = ["us-east-1a", "us-east-1b"]

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]

  enable_nat_gateway = false
  enable_flow_logs   = false

  tags = {
    Environment = "test"
  }
}

########################################
# Single NAT -- ~$36/mo
########################################
# One NAT gateway in the first AZ, all private subnets route through it.
# Cheapest option with internet access. Trade-off: single point of failure
# and cross-AZ data transfer costs ($0.01/GB).
# Good for: dev, staging, side projects, non-critical workloads.

module "vpc_single_nat" {
  source = "../"

  name_prefix = "myapp-dev"
  cidr_block  = "10.1.0.0/16"
  azs         = ["us-east-1a", "us-east-1b"]

  public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24"]
  private_subnet_cidrs = ["10.1.10.0/24", "10.1.11.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true

  enable_flow_logs        = true
  flow_log_retention_days = 7

  tags = {
    Environment = "dev"
  }
}

########################################
# Multi NAT, 2 AZ -- ~$72/mo
########################################
# One NAT per AZ. No cross-AZ traffic, survives a single AZ failure.
# This is the sweet spot for most production workloads. Meets AWS
# Well-Architected recommendations without overspending.
# Good for: production at startups, small-to-mid companies, most workloads.

module "vpc_prod_2az" {
  source = "../"

  name_prefix = "myapp-prod"
  cidr_block  = "10.2.0.0/16"
  azs         = ["us-east-1a", "us-east-1b"]

  public_subnet_cidrs   = ["10.2.1.0/24", "10.2.2.0/24"]
  private_subnet_cidrs  = ["10.2.10.0/24", "10.2.11.0/24"]
  database_subnet_cidrs = ["10.2.20.0/24", "10.2.21.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false

  enable_flow_logs        = true
  flow_log_retention_days = 90

  tags = {
    Environment = "production"
  }
}

########################################
# Multi NAT, 3 AZ -- ~$108/mo
########################################
# Maximum redundancy. One NAT per AZ across 3 AZs. Only justified at
# large company scale where you need to survive a full AZ outage with
# zero cross-AZ dependency. The incremental cost over 2 AZ is ~$36/mo
# for a marginal HA improvement most orgs will never need.
# Good for: large enterprises, regulated industries, mission-critical systems.

module "vpc_prod_3az" {
  source = "../"

  name_prefix = "myapp-prod"
  cidr_block  = "10.3.0.0/16"
  azs         = ["us-east-1a", "us-east-1b", "us-east-1c"]

  public_subnet_cidrs   = ["10.3.1.0/24", "10.3.2.0/24", "10.3.3.0/24"]
  private_subnet_cidrs  = ["10.3.10.0/24", "10.3.11.0/24", "10.3.12.0/24"]
  database_subnet_cidrs = ["10.3.20.0/24", "10.3.21.0/24", "10.3.22.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false

  enable_flow_logs        = true
  flow_log_retention_days = 90

  tags = {
    Environment = "production"
  }
}
