########################################
# EKS Fargate Profile Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, per pod running 24/7):
#
# | Pod Size (requests)     | vCPU Cost | Memory Cost | Total/pod/mo |
# |-------------------------|-----------|-------------|--------------|
# | 0.25 vCPU / 0.5 GB     | $7.39     | $1.62       | ~$9/mo       |
# | 0.5 vCPU / 1 GB        | $14.78    | $3.24       | ~$18/mo      |
# | 1 vCPU / 2 GB           | $29.55    | $6.49       | ~$36/mo      |
# | 2 vCPU / 4 GB           | $59.10    | $12.98      | ~$72/mo      |
#
# Fargate is ~2-3x more expensive per vCPU-hour than EC2, but eliminates
# node management overhead. Best for low-traffic, system, or bursty workloads.
#

########################################
# CoreDNS on Fargate -- ~$18/mo (2 pods)
########################################
# Running CoreDNS on Fargate means you don't need EC2 nodes for DNS.
# Useful for Fargate-only clusters. Requires patching the coredns deployment
# to remove the `eks.amazonaws.com/compute-type: ec2` annotation.

module "fargate_coredns" {
  source = "../"

  name_prefix  = "myapp-prod"
  profile_name = "coredns"
  cluster_name = module.eks.cluster_name

  subnet_ids = module.vpc.private_subnet_ids

  selectors = [{
    namespace = "kube-system"
    labels = {
      "k8s-app" = "kube-dns"
    }
  }]

  tags = {
    Environment = "production"
  }
}

########################################
# Monitoring namespace -- cost varies by pod count
########################################
# All pods in the monitoring namespace run on Fargate.
# Good for: Prometheus, Grafana, or lightweight monitoring
# that doesn't justify dedicated nodes.

module "fargate_monitoring" {
  source = "../"

  name_prefix  = "myapp-prod"
  profile_name = "monitoring"
  cluster_name = module.eks.cluster_name

  subnet_ids = module.vpc.private_subnet_ids

  selectors = [{
    namespace = "monitoring"
  }]

  tags = {
    Environment = "production"
  }
}

########################################
# Selective pods via label -- cost varies
########################################
# Only pods explicitly labeled run on Fargate. Use this to
# opt individual services into Fargate without moving an
# entire namespace.

module "fargate_selective" {
  source = "../"

  name_prefix  = "myapp-prod"
  profile_name = "fargate-opt-in"
  cluster_name = module.eks.cluster_name

  subnet_ids = module.vpc.private_subnet_ids

  selectors = [
    {
      namespace = "app"
      labels = {
        "compute" = "fargate"
      }
    },
    {
      namespace = "jobs"
      labels = {
        "compute" = "fargate"
      }
    },
  ]

  tags = {
    Environment = "production"
  }
}
