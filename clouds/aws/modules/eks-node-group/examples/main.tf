########################################
# EKS Node Group Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, per node group):
#
# | Config              | Instance    | Capacity  | Nodes | Cost/mo   | Use Case                       |
# |---------------------|-------------|-----------|-------|-----------|--------------------------------|
# | Dev minimal         | t3.medium   | On-Demand | 2     | ~$62      | Dev/test clusters              |
# | Dev cheap           | t3.medium   | Spot      | 2     | ~$20-26   | Throwaway, fault-tolerant dev  |
# | Prod general        | m5.large    | On-Demand | 3     | ~$214     | Standard production workloads  |
# | Prod + spot workers | m5.large    | Spot      | 2-10  | ~$42-280  | Batch, async, CI runners       |
# | GPU workloads       | g4dn.xlarge | On-Demand | 1-3   | ~$381-1143| ML inference, GPU jobs         |
#
# EBS storage adds ~$1.60/node (20 GB gp3). Negligible vs instance cost.
#

########################################
# Dev -- ~$62/mo (On-Demand) or ~$20-26/mo (Spot)
########################################
# Small, cheap nodes for development. t3 burstable instances
# are fine for light workloads and keep costs low.

module "node_group_dev" {
  source = "../"

  name_prefix     = "myapp-dev"
  node_group_name = "general"
  cluster_name    = module.eks.cluster_name

  subnet_ids = module.vpc.private_subnet_ids

  instance_types = ["t3.medium"]
  capacity_type  = "ON_DEMAND"
  disk_size_gb   = 20

  desired_size = 2
  min_size     = 1
  max_size     = 3

  labels = {
    environment = "dev"
    workload    = "general"
  }

  tags = {
    Environment = "dev"
  }
}

########################################
# Production General -- ~$214/mo (3x m5.large)
########################################
# Stable on-demand nodes for production workloads. m5.large gives
# a good balance of CPU and memory for most web services.
# 3 nodes across AZs for HA.

module "node_group_prod_general" {
  source = "../"

  name_prefix     = "myapp-prod"
  node_group_name = "general"
  cluster_name    = module.eks.cluster_name

  subnet_ids      = module.vpc.private_subnet_ids
  cluster_version = "1.31"

  instance_types = ["m5.large", "m5a.large"] # m5a as fallback if m5 capacity is tight
  capacity_type  = "ON_DEMAND"
  ami_type       = "AL2023_x86_64_STANDARD"
  disk_size_gb   = 50

  desired_size    = 3
  min_size        = 2
  max_size        = 6
  max_unavailable = 1

  labels = {
    environment = "production"
    workload    = "general"
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Production Spot -- ~$42-280/mo (2-10x m5.large spot)
########################################
# Spot nodes for fault-tolerant workloads: batch jobs, async workers,
# CI runners. Multiple instance types improve spot availability.
# Taint ensures only tolerant pods land here.

module "node_group_prod_spot" {
  source = "../"

  name_prefix     = "myapp-prod"
  node_group_name = "spot-workers"
  cluster_name    = module.eks.cluster_name

  subnet_ids      = module.vpc.private_subnet_ids
  cluster_version = "1.31"

  instance_types = ["m5.large", "m5a.large", "m5d.large", "m4.large"]
  capacity_type  = "SPOT"
  disk_size_gb   = 30

  desired_size    = 2
  min_size        = 0
  max_size        = 10
  max_unavailable = 2

  labels = {
    environment = "production"
    workload    = "spot-workers"
  }

  taints = [{
    key    = "spot"
    value  = "true"
    effect = "NO_SCHEDULE"
  }]

  tags = {
    Environment = "production"
  }
}

########################################
# Production ARM (Graviton) -- ~$170/mo (3x m6g.large)
########################################
# Graviton nodes are ~20% cheaper than x86 equivalents with comparable
# performance. Requires ARM-compatible container images. Good default
# for new services with no x86 dependency.

module "node_group_prod_arm" {
  source = "../"

  name_prefix     = "myapp-prod"
  node_group_name = "arm"
  cluster_name    = module.eks.cluster_name

  subnet_ids      = module.vpc.private_subnet_ids
  cluster_version = "1.31"

  instance_types = ["m6g.large", "m7g.large"]
  capacity_type  = "ON_DEMAND"
  ami_type       = "AL2023_ARM_64_STANDARD"
  disk_size_gb   = 50

  desired_size    = 3
  min_size        = 2
  max_size        = 6
  max_unavailable = 1

  labels = {
    environment = "production"
    workload    = "arm"
    arch        = "arm64"
  }

  taints = [{
    key    = "arch"
    value  = "arm64"
    effect = "NO_SCHEDULE"
  }]

  tags = {
    Environment = "production"
  }
}
