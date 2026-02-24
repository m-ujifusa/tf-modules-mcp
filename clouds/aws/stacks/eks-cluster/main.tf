########################################
# EKS Cluster Stack
########################################
#
# Full EKS stack wiring: VPC -> EKS Cluster -> Node Groups -> IRSA
#
# This stack demonstrates how modules compose together for a
# production EKS deployment. All output-to-input wiring is shown.
#
# Estimated Monthly Cost (us-east-1):
#   VPC (2-AZ, multi-NAT):     ~$72
#   EKS control plane:          ~$73
#   KMS key:                     ~$1
#   Node group (3x m5.large):  ~$214
#   Spot workers (2x m5.large): ~$42-56
#   CloudWatch logs:            ~$20-50
#   -----------------------------------
#   Total:                     ~$422-466/mo
#

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

########################################
# Variables
########################################

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (e.g., prod, staging)"
  type        = string
  default     = "prod"
}

variable "name" {
  description = "Project name used as prefix for all resources"
  type        = string
  default     = "myapp"
}

locals {
  name_prefix = "${var.name}-${var.environment}"
  azs         = ["${var.region}a", "${var.region}b"]

  common_tags = {
    Project     = var.name
    Environment = var.environment
    ManagedBy   = "terraform"
    Stack       = "eks-cluster"
  }
}

########################################
# Layer 1: VPC
########################################

module "vpc" {
  source = "../../modules/vpc"

  name_prefix = local.name_prefix
  cidr_block  = "10.0.0.0/16"
  azs         = local.azs

  public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs  = ["10.0.10.0/24", "10.0.11.0/24"]
  database_subnet_cidrs = ["10.0.20.0/24", "10.0.21.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false

  enable_flow_logs        = true
  flow_log_retention_days = 90

  tags = local.common_tags
}

########################################
# Layer 2: EKS Cluster
########################################
# Consumes: vpc.vpc_id, vpc.private_subnet_ids

module "eks" {
  source = "../../modules/eks-cluster"

  name_prefix     = local.name_prefix
  cluster_version = "1.31"

  vpc_id     = module.vpc.vpc_id             # <-- wired from vpc
  subnet_ids = module.vpc.private_subnet_ids # <-- wired from vpc

  endpoint_public_access  = true
  endpoint_private_access = true
  public_access_cidrs     = ["203.0.113.0/24"] # Replace with your IP/VPN CIDR

  enabled_log_types  = ["api", "audit", "authenticator"]
  log_retention_days = 90

  enable_secrets_encryption = true

  cluster_addons = {
    vpc-cni = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    coredns = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    kube-proxy = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    eks-pod-identity-agent = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
  }

  tags = local.common_tags
}

########################################
# Layer 3a: General Purpose Node Group
########################################
# Consumes: eks.cluster_name, vpc.private_subnet_ids

module "node_group_general" {
  source = "../../modules/eks-node-group"

  name_prefix     = local.name_prefix
  node_group_name = "general"

  cluster_name    = module.eks.cluster_name # <-- wired from eks
  cluster_version = "1.31"
  subnet_ids      = module.vpc.private_subnet_ids # <-- wired from vpc

  instance_types = ["m5.large", "m5a.large"]
  capacity_type  = "ON_DEMAND"
  disk_size_gb   = 50

  desired_size    = 3
  min_size        = 2
  max_size        = 6
  max_unavailable = 1

  labels = {
    workload = "general"
  }

  tags = local.common_tags
}

########################################
# Layer 3b: Spot Worker Node Group
########################################
# Consumes: eks.cluster_name, vpc.private_subnet_ids

module "node_group_spot" {
  source = "../../modules/eks-node-group"

  name_prefix     = local.name_prefix
  node_group_name = "spot-workers"

  cluster_name    = module.eks.cluster_name # <-- wired from eks
  cluster_version = "1.31"
  subnet_ids      = module.vpc.private_subnet_ids # <-- wired from vpc

  instance_types = ["m5.large", "m5a.large", "m5d.large", "m4.large"]
  capacity_type  = "SPOT"
  disk_size_gb   = 30

  desired_size    = 2
  min_size        = 0
  max_size        = 10
  max_unavailable = 2

  labels = {
    workload = "spot-workers"
  }

  taints = [{
    key    = "spot"
    value  = "true"
    effect = "NO_SCHEDULE"
  }]

  tags = local.common_tags
}

########################################
# Layer 4a: IRSA -- AWS Load Balancer Controller
########################################
# Consumes: eks.oidc_provider_arn, eks.oidc_provider_url

module "irsa_lb_controller" {
  source = "../../modules/eks-irsa"

  name_prefix      = local.name_prefix
  role_name_suffix = "aws-lb-controller"

  use_pod_identity = false

  oidc_provider_arn = module.eks.oidc_provider_arn # <-- wired from eks
  oidc_provider_url = module.eks.oidc_provider_url # <-- wired from eks

  service_account_namespace = "kube-system"
  service_account_name      = "aws-load-balancer-controller"

  policy_arns = [aws_iam_policy.lb_controller.arn]

  tags = local.common_tags
}

# The LB controller IAM policy -- sourced from AWS official docs
resource "aws_iam_policy" "lb_controller" {
  name        = "${local.name_prefix}-aws-lb-controller"
  description = "IAM policy for AWS Load Balancer Controller"

  # In practice, download the official policy JSON from:
  # https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/main/docs/install/iam_policy.json
  policy = file("policies/lb-controller-policy.json")

  tags = local.common_tags
}

########################################
# Layer 4b: IRSA -- External DNS
########################################
# Consumes: eks.oidc_provider_arn, eks.oidc_provider_url

module "irsa_external_dns" {
  source = "../../modules/eks-irsa"

  name_prefix      = local.name_prefix
  role_name_suffix = "external-dns"

  use_pod_identity = false

  oidc_provider_arn = module.eks.oidc_provider_arn # <-- wired from eks
  oidc_provider_url = module.eks.oidc_provider_url # <-- wired from eks

  service_account_namespace = "kube-system"
  service_account_name      = "external-dns"

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["route53:ChangeResourceRecordSets"]
        Resource = ["arn:aws:route53:::hostedzone/*"]
      },
      {
        Effect = "Allow"
        Action = [
          "route53:ListHostedZones",
          "route53:ListResourceRecordSets",
          "route53:ListTagsForResource",
        ]
        Resource = ["*"]
      },
    ]
  })

  tags = local.common_tags
}

########################################
# Layer 4c: Pod Identity -- App Backend
########################################
# Consumes: eks.cluster_name (Pod Identity mode, no OIDC needed)

module "pod_identity_app" {
  source = "../../modules/eks-irsa"

  name_prefix      = local.name_prefix
  role_name_suffix = "app-backend"

  use_pod_identity = true
  cluster_name     = module.eks.cluster_name # <-- wired from eks

  service_account_namespace = "app"
  service_account_name      = "backend"

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:PutObject",
      ]
      Resource = ["arn:aws:s3:::${local.name_prefix}-uploads/*"]
    }]
  })

  tags = local.common_tags
}

########################################
# Outputs
########################################

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  value = module.eks.cluster_certificate_authority_data
}

output "node_group_general_name" {
  value = module.node_group_general.node_group_name
}

output "node_group_spot_name" {
  value = module.node_group_spot.node_group_name
}

output "lb_controller_role_arn" {
  value = module.irsa_lb_controller.role_arn
}

output "external_dns_role_arn" {
  value = module.irsa_external_dns.role_arn
}

output "app_backend_role_arn" {
  value = module.pod_identity_app.role_arn
}
