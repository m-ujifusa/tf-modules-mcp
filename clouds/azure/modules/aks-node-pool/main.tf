########################################
# Estimated Monthly Costs (East US)
########################################
#
# Node pool costs = VM cost * node count. Spot instances save 60-80%.
#
# | VM Size               | vCPU | RAM    | GPU | On-Demand  | Spot (est.)  |
# |------------------------|------|--------|-----|------------|--------------|
# | Standard_D2s_v5        | 2    | 8 GB   | --  | ~$70/mo    | ~$14-21/mo   |
# | Standard_D4s_v5        | 4    | 16 GB  | --  | ~$140/mo   | ~$28-42/mo   |
# | Standard_D8s_v5        | 8    | 32 GB  | --  | ~$281/mo   | ~$56-84/mo   |
# | Standard_D16s_v5       | 16   | 64 GB  | --  | ~$562/mo   | ~$112-168/mo |
# | Standard_NC6s_v3       | 6    | 112 GB | 1   | ~$913/mo   | ~$183-274/mo |
# | Standard_NC12s_v3      | 12   | 224 GB | 2   | ~$1,826/mo | ~$365-548/mo |
#
# Example total costs (Standard_D4s_v5, East US):
#   Dev (1 node, spot):                  ~$28-42/mo
#   Staging (2 nodes, on-demand):        ~$280/mo
#   Prod (3-10 nodes, autoscaling):      ~$420-1,400/mo
#   GPU pool (1 NC6s_v3, spot):          ~$183-274/mo
#
# Note: OS disk adds cost if using Managed (Premium SSD). Ephemeral disks
# use the VM's cache/temp disk at no extra charge.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "aks-node-pool"
  })
}

########################################
# User Node Pool
########################################
# Additional node pool attached to an existing AKS cluster.
# Use for workload isolation (CPU vs GPU), spot instances,
# or separating system pods from application pods.

resource "azurerm_kubernetes_cluster_node_pool" "this" {
  name                  = var.node_pool_name
  kubernetes_cluster_id = var.cluster_id
  vm_size               = var.vm_size

  # Node count & autoscaling
  node_count           = var.enable_autoscaling ? null : var.node_count
  auto_scaling_enabled = var.enable_autoscaling
  min_count            = var.enable_autoscaling ? var.min_count : null
  max_count            = var.enable_autoscaling ? var.max_count : null

  # OS disk
  os_disk_size_gb = var.os_disk_size_gb
  os_disk_type    = var.os_disk_type

  # Availability zones
  zones = var.availability_zones

  # Networking
  vnet_subnet_id = var.subnet_id
  max_pods       = var.max_pods

  # Node pool mode (User = application workloads, System = system pods)
  mode = "User"

  # Labels & taints for workload scheduling
  node_labels = var.node_labels
  node_taints = var.node_taints

  # Spot instances (equivalent to EC2 Spot in eks-node-group)
  priority        = var.enable_spot ? "Spot" : "Regular"
  eviction_policy = var.enable_spot ? "Delete" : null
  spot_max_price  = var.enable_spot ? var.spot_max_price : null

  # Upgrade settings
  upgrade_settings {
    max_surge = var.max_surge
  }

  tags = merge(local.common_tags, {
    Name     = "${var.name_prefix}-${var.node_pool_name}"
    NodePool = var.node_pool_name
  })

  lifecycle {
    ignore_changes = [
      node_count, # Managed by cluster autoscaler
    ]
  }
}
