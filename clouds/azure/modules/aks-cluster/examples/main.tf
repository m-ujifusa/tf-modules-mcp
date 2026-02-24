########################################
# AKS Cluster Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US, control plane + system nodes only):
#
# | Configuration             | Control Plane | System Nodes   | Logs (est.)  | Total         |
# |---------------------------|---------------|----------------|--------------|---------------|
# | Dev (Free tier, 1 node)   | $0            | ~$70           | $0           | ~$70/mo       |
# | Staging (Standard, 2 nodes)| $73          | ~$140          | $10-30       | ~$223-243/mo  |
# | Prod (Standard, 3 nodes)  | $73           | ~$210          | $50-200      | ~$333-483/mo  |
#
# User node pool costs are separate -- see aks-node-pool module.
#

########################################
# Dev -- ~$70/mo
########################################
# Free tier, single node, no monitoring. Public API server.
# Good for: learning, development, throwaway clusters.

module "aks_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  kubernetes_version = "1.31"
  sku_tier           = "Free"
  subnet_id          = module.vnet.private_subnet_ids[0]

  system_node_pool_vm_size            = "Standard_D2s_v5"
  system_node_pool_node_count         = 1
  system_node_pool_enable_autoscaling = false
  availability_zones                  = []

  private_cluster_enabled = false
  enable_azure_rbac       = false
  enable_monitoring       = false

  automatic_upgrade_channel = "patch"

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$223-243/mo
########################################
# Standard tier with SLA, 2 nodes, monitoring enabled.
# Restricted API server access. Mirrors prod config.

module "aks_staging" {
  source = "../"

  name_prefix         = "myapp-staging"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  kubernetes_version = "1.31"
  sku_tier           = "Standard"
  subnet_id          = module.vnet.private_subnet_ids[0]

  system_node_pool_vm_size            = "Standard_D2s_v5"
  system_node_pool_node_count         = 2
  system_node_pool_enable_autoscaling = true
  system_node_pool_min_count          = 2
  system_node_pool_max_count          = 4
  availability_zones                  = ["1", "2"]

  api_server_authorized_ip_ranges = ["203.0.113.0/24"] # Replace with your office/VPN CIDR

  enable_azure_rbac        = true
  enable_workload_identity = true
  enable_monitoring        = true
  log_retention_days       = 30
  enabled_log_categories   = ["kube-apiserver", "kube-audit", "kube-controller-manager"]

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$333-483/mo
########################################
# Standard tier, 3 zone-redundant nodes, full monitoring,
# private cluster. Requires VPN/bastion for kubectl.

module "aks_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  kubernetes_version = "1.31"
  sku_tier           = "Standard"
  subnet_id          = module.vnet.private_subnet_ids[0]

  system_node_pool_vm_size            = "Standard_D2s_v5"
  system_node_pool_node_count         = 3
  system_node_pool_enable_autoscaling = true
  system_node_pool_min_count          = 3
  system_node_pool_max_count          = 5
  availability_zones                  = ["1", "2", "3"]

  private_cluster_enabled = true

  enable_azure_rbac        = true
  enable_workload_identity = true
  enable_monitoring        = true
  log_retention_days       = 90
  enabled_log_categories   = ["kube-apiserver", "kube-audit", "kube-audit-admin", "kube-controller-manager", "kube-scheduler", "cluster-autoscaler"]

  automatic_upgrade_channel = "stable"

  maintenance_window = {
    frequency   = "Weekly"
    interval    = 1
    day_of_week = "Sunday"
    start_time  = "03:00"
    duration    = 4
    utc_offset  = "+00:00"
  }

  tags = {
    Environment = "production"
  }
}
