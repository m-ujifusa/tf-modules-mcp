########################################
# EKS Cluster Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, control plane only -- no nodes):
#
# | Configuration             | Control Plane | KMS   | Logs (est.)  | Total         |
# |---------------------------|---------------|-------|--------------|---------------|
# | Dev (minimal)             | $73           | $0    | $5-15        | ~$78-88/mo    |
# | Staging (encryption, some)| $73           | $1    | $15-30       | ~$89-104/mo   |
# | Prod (encryption, all)    | $73           | $1    | $20-100+     | ~$95-175/mo   |
#
# Node/Fargate costs are separate -- see eks-node-group and eks-fargate-profile modules.
#

########################################
# Dev -- ~$78-88/mo
########################################
# Public endpoint, no encryption, minimal logging.
# Good for: learning, development, throwaway clusters.

module "eks_dev" {
  source = "../"

  name_prefix     = "myapp-dev"
  cluster_version = "1.31"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  endpoint_public_access  = true
  endpoint_private_access = true

  enabled_log_types  = ["api", "audit"]
  log_retention_days = 7

  enable_secrets_encryption = false

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$89-104/mo
########################################
# Public + private endpoints with CIDR restriction, encryption on,
# moderate logging. Mirrors prod config at lower log volume.
# Good for: pre-production validation, integration testing.

module "eks_staging" {
  source = "../"

  name_prefix     = "myapp-staging"
  cluster_version = "1.31"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  endpoint_public_access  = true
  endpoint_private_access = true
  public_access_cidrs     = ["203.0.113.0/24"] # Replace with your office/VPN CIDR

  enabled_log_types  = ["api", "audit", "authenticator"]
  log_retention_days = 30

  enable_secrets_encryption = true

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$95-175/mo
########################################
# Private endpoint only (requires VPN/bastion), encryption on,
# all log types, access entries for team IAM roles.
# Good for: real workloads, regulated environments.

module "eks_prod" {
  source = "../"

  name_prefix     = "myapp-prod"
  cluster_version = "1.31"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  endpoint_public_access  = false
  endpoint_private_access = true

  enabled_log_types  = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  log_retention_days = 90

  enable_secrets_encryption = true

  authentication_mode = "API_AND_CONFIG_MAP"

  access_entries = {
    admin = {
      principal_arn = "arn:aws:iam::123456789012:role/DevOpsAdmin"
      policy_associations = {
        cluster_admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
    developers = {
      principal_arn = "arn:aws:iam::123456789012:role/Developers"
      policy_associations = {
        namespace_admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminPolicy"
          access_scope = {
            type       = "namespace"
            namespaces = ["app", "monitoring"]
          }
        }
      }
    }
  }

  tags = {
    Environment = "production"
  }
}
