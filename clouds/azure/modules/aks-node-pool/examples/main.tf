########################################
# AKS Node Pool Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US, Standard_D4s_v5 = 4 vCPU, 16 GB):
#
# | Configuration                        | Per Node   | Nodes | Total          |
# |--------------------------------------|------------|-------|----------------|
# | Dev (1 spot node)                    | ~$28-42    | 1     | ~$28-42/mo     |
# | Staging (2 on-demand nodes)          | ~$140      | 2     | ~$280/mo       |
# | Prod (3-10 on-demand, autoscaling)   | ~$140      | 3-10  | ~$420-1,400/mo |
# | GPU (1 NC6s_v3 spot)                 | ~$183-274  | 1     | ~$183-274/mo   |
# | Batch (1-5 D8s_v5 spot)             | ~$56-84    | 1-5   | ~$56-420/mo    |
#
# Spot pricing is 60-80% less than on-demand. Spot VMs can be evicted.
# Use spot for fault-tolerant, stateless workloads only.
#

########################################
# Dev -- ~$28-42/mo (1 spot node)
########################################
# Cheap spot node for development. No autoscaling, no HA.
# Good for: local testing, dev namespaces, throwaway workloads.

module "nodepool_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  cluster_id     = module.aks.cluster_id
  node_pool_name = "workers"

  vm_size            = "Standard_D2s_v5"
  node_count         = 1
  enable_autoscaling = false
  availability_zones = []

  os_disk_size_gb = 50
  os_disk_type    = "Managed"
  max_pods        = 30
  subnet_id       = module.vnet.private_subnet_ids[0]

  enable_spot    = true
  spot_max_price = -1

  node_labels = {
    environment = "dev"
    workload    = "general"
  }

  max_surge = "1"

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$280/mo (2 on-demand nodes)
########################################
# On-demand nodes with autoscaling. Mirrors prod layout
# but smaller scale. Two zones for basic HA.

module "nodepool_staging" {
  source = "../"

  name_prefix         = "myapp-staging"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  cluster_id     = module.aks.cluster_id
  node_pool_name = "workers"

  vm_size            = "Standard_D4s_v5"
  enable_autoscaling = true
  min_count          = 2
  max_count          = 4
  availability_zones = ["1", "2"]

  os_disk_size_gb = 128
  os_disk_type    = "Managed"
  max_pods        = 30
  subnet_id       = module.vnet.private_subnet_ids[0]

  node_labels = {
    environment = "staging"
    workload    = "general"
  }

  max_surge = "33%"

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$420-1,400/mo (3-10 nodes)
########################################
# On-demand nodes across 3 zones with autoscaling.
# Ephemeral OS disk for faster boot and lower cost.

module "nodepool_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  cluster_id     = module.aks.cluster_id
  node_pool_name = "workers"

  vm_size            = "Standard_D4s_v5"
  enable_autoscaling = true
  min_count          = 3
  max_count          = 10
  availability_zones = ["1", "2", "3"]

  os_disk_size_gb = 128
  os_disk_type    = "Ephemeral"
  max_pods        = 30
  subnet_id       = module.vnet.private_subnet_ids[0]

  node_labels = {
    environment = "production"
    workload    = "general"
  }

  max_surge = "33%"

  tags = {
    Environment = "production"
  }
}

########################################
# GPU Pool -- ~$183-274/mo (1 spot GPU node)
########################################
# Spot GPU node for ML inference. Tainted so only GPU
# workloads with tolerations are scheduled here.

module "nodepool_gpu" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  cluster_id     = module.aks.cluster_id
  node_pool_name = "gpu"

  vm_size            = "Standard_NC6s_v3"
  enable_autoscaling = true
  min_count          = 0
  max_count          = 3
  availability_zones = ["1"]

  os_disk_size_gb = 128
  os_disk_type    = "Managed"
  max_pods        = 30
  subnet_id       = module.vnet.private_subnet_ids[0]

  enable_spot    = true
  spot_max_price = -1

  node_labels = {
    workload    = "gpu"
    accelerator = "nvidia"
  }

  node_taints = [
    "workload=gpu:NoSchedule",
  ]

  max_surge = "1"

  tags = {
    Environment = "production"
    Workload    = "gpu"
  }
}

########################################
# Batch / CI Pool -- ~$56-420/mo (1-5 spot nodes)
########################################
# Spot nodes for batch processing and CI/CD jobs.
# Tainted to isolate from regular workloads.
# Scales to zero when idle to save costs.

module "nodepool_batch" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  cluster_id     = module.aks.cluster_id
  node_pool_name = "batch"

  vm_size            = "Standard_D8s_v5"
  enable_autoscaling = true
  min_count          = 0
  max_count          = 5
  availability_zones = ["1", "2", "3"]

  os_disk_size_gb = 256
  os_disk_type    = "Managed"
  max_pods        = 50
  subnet_id       = module.vnet.private_subnet_ids[0]

  enable_spot    = true
  spot_max_price = -1

  node_labels = {
    workload = "batch"
  }

  node_taints = [
    "workload=batch:NoSchedule",
  ]

  max_surge = "1"

  tags = {
    Environment = "production"
    Workload    = "batch"
  }
}
