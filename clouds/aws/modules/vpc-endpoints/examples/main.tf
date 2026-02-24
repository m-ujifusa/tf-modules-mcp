########################################
# VPC Endpoints Module -- Example Configurations
########################################
#
# | Configuration                   | Cost/mo  | Use case                          |
# |---------------------------------|----------|-----------------------------------|
# | Gateway only (S3 + DynamoDB)    | $0       | Keep traffic off public internet  |
# | + EKS interface endpoints (3AZ) | ~$130    | Private EKS cluster               |
# | + Full private endpoints (3AZ)  | ~$300+   | Fully air-gapped VPC              |
#

########################################
# Free Tier -- Gateway endpoints only
########################################

module "endpoints_free" {
  source = "../"

  name_prefix = "myapp-dev"
  vpc_id      = module.vpc.vpc_id
  vpc_cidr    = module.vpc.vpc_cidr
  region      = "us-east-1"

  route_table_ids = module.vpc.private_route_table_ids

  gateway_endpoints   = ["s3", "dynamodb"]
  interface_endpoints = []

  tags = {
    Environment = "dev"
  }
}

########################################
# EKS Private Cluster -- ECR + core endpoints
########################################

module "endpoints_eks" {
  source = "../"

  name_prefix = "myapp-prod"
  vpc_id      = module.vpc.vpc_id
  vpc_cidr    = module.vpc.vpc_cidr
  region      = "us-east-1"

  route_table_ids = module.vpc.private_route_table_ids
  subnet_ids      = module.vpc.private_subnet_ids

  gateway_endpoints = ["s3", "dynamodb"]

  # Required for private EKS clusters and Fargate
  interface_endpoints = [
    "ecr.api",
    "ecr.dkr",
    "ec2",
    "ec2messages",
    "sts",
    "logs",
    "ssm",
    "ssmmessages",
    "kms",
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# Full Air-Gap -- All common endpoints
########################################

module "endpoints_full" {
  source = "../"

  name_prefix = "myapp-isolated"
  vpc_id      = module.vpc.vpc_id
  vpc_cidr    = module.vpc.vpc_cidr
  region      = "us-east-1"

  route_table_ids = module.vpc.private_route_table_ids
  subnet_ids      = module.vpc.private_subnet_ids

  gateway_endpoints = ["s3", "dynamodb"]

  interface_endpoints = [
    "ecr.api",
    "ecr.dkr",
    "ec2",
    "ec2messages",
    "sts",
    "logs",
    "ssm",
    "ssmmessages",
    "kms",
    "secretsmanager",
    "execute-api",
    "monitoring",
    "xray",
  ]

  tags = {
    Environment = "production"
    Tier        = "isolated"
  }
}
