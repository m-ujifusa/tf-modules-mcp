########################################
# Estimated Monthly Costs (East US)
########################################
#
# AKS control plane:
#   Free tier:     $0/mo    -- dev, testing (no SLA, limited API server availability)
#   Standard tier: ~$73/mo  -- production (99.95% SLA for multi-AZ)
#   Premium tier:  ~$146/mo -- mission-critical (99.99% SLA, long-term support)
#
# System node pool (minimum required):
#   Standard_D2s_v5 (2 vCPU, 8 GB):  ~$70/mo per node
#   3 nodes across zones:             ~$210/mo (recommended for production)
#   1 node (no HA):                   ~$70/mo (dev/testing)
#
# Log Analytics workspace:
#   Ingestion: ~$2.76/GB
#   Retention: first 31 days free, then ~$0.10/GB/mo
#   Dev cluster:  ~$10-30/mo
#   Prod cluster: ~$50-200/mo depending on workload
#
# Azure Monitor Container Insights:
#   Included with Log Analytics ingestion costs above
#
# Total (no user node pools):
#   Dev (Free tier, 1 node, no monitoring):  ~$70/mo
#   Staging (Standard, 2 nodes, monitoring): ~$223-253/mo
#   Prod (Standard, 3 nodes, monitoring):    ~$333-533/mo
#
# Note: User node pool costs are separate -- see aks-node-pool module.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "aks-cluster"
  })
}

########################################
# User-Assigned Managed Identity
########################################
# AKS uses this identity for managing Azure resources (load balancers,
# disks, public IPs, etc.). Preferred over service principals.

resource "azurerm_user_assigned_identity" "cluster" {
  name                = "${var.name_prefix}-aks"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = local.common_tags
}

########################################
# Log Analytics Workspace
########################################

resource "azurerm_log_analytics_workspace" "cluster" {
  count = var.enable_monitoring ? 1 : 0

  name                = "${var.name_prefix}-aks-logs"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku               = "PerGB2018"
  retention_in_days = var.log_retention_days

  tags = local.common_tags
}

########################################
# AKS Cluster
########################################

resource "azurerm_kubernetes_cluster" "this" {
  name                = "${var.name_prefix}-aks"
  resource_group_name = var.resource_group_name
  location            = var.location

  dns_prefix              = var.name_prefix
  kubernetes_version      = var.kubernetes_version
  sku_tier                = var.sku_tier
  private_cluster_enabled = var.private_cluster_enabled

  # Managed identity (preferred over service principals)
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.cluster.id]
  }

  # Default system node pool -- runs system pods (CoreDNS, metrics-server, etc.)
  default_node_pool {
    name                 = "system"
    vm_size              = var.system_node_pool_vm_size
    node_count           = var.system_node_pool_node_count
    auto_scaling_enabled = var.system_node_pool_enable_autoscaling
    min_count            = var.system_node_pool_enable_autoscaling ? var.system_node_pool_min_count : null
    max_count            = var.system_node_pool_enable_autoscaling ? var.system_node_pool_max_count : null
    os_disk_size_gb      = var.system_node_pool_os_disk_size_gb
    os_disk_type         = var.system_node_pool_os_disk_type
    vnet_subnet_id       = var.subnet_id
    zones                = var.availability_zones

    temporary_name_for_rotation = "systmp"

    node_labels = {
      "nodepool-type" = "system"
    }

    upgrade_settings {
      max_surge = "33%"
    }
  }

  # Network configuration
  network_profile {
    network_plugin    = var.network_plugin
    network_policy    = var.network_policy
    service_cidr      = var.service_cidr
    dns_service_ip    = var.dns_service_ip
    load_balancer_sku = "standard"
    outbound_type     = var.outbound_type
  }

  # Azure AD RBAC
  dynamic "azure_active_directory_role_based_access_control" {
    for_each = var.enable_azure_rbac ? [1] : []

    content {
      azure_rbac_enabled = true
      tenant_id          = var.tenant_id
    }
  }

  # OIDC issuer for workload identity
  oidc_issuer_enabled       = var.enable_workload_identity
  workload_identity_enabled = var.enable_workload_identity

  # Container Insights (monitoring)
  dynamic "oms_agent" {
    for_each = var.enable_monitoring ? [1] : []

    content {
      log_analytics_workspace_id = azurerm_log_analytics_workspace.cluster[0].id
    }
  }

  # Auto-upgrade channel
  automatic_upgrade_channel = var.automatic_upgrade_channel

  # Maintenance window
  dynamic "maintenance_window_auto_upgrade" {
    for_each = var.maintenance_window != null ? [var.maintenance_window] : []

    content {
      frequency   = maintenance_window_auto_upgrade.value.frequency
      interval    = maintenance_window_auto_upgrade.value.interval
      day_of_week = maintenance_window_auto_upgrade.value.day_of_week
      start_time  = maintenance_window_auto_upgrade.value.start_time
      duration    = maintenance_window_auto_upgrade.value.duration
      utc_offset  = maintenance_window_auto_upgrade.value.utc_offset
    }
  }

  # API server access
  dynamic "api_server_access_profile" {
    for_each = length(var.api_server_authorized_ip_ranges) > 0 ? [1] : []

    content {
      authorized_ip_ranges = var.api_server_authorized_ip_ranges
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-aks"
  })

  lifecycle {
    ignore_changes = [
      default_node_pool[0].node_count, # Managed by autoscaler
    ]
  }
}

########################################
# Diagnostic Settings
########################################
# Send control plane logs to Log Analytics (equivalent to EKS
# CloudWatch log types: api, audit, authenticator, etc.)

resource "azurerm_monitor_diagnostic_setting" "cluster" {
  count = var.enable_monitoring ? 1 : 0

  name                       = "${var.name_prefix}-aks-diag"
  target_resource_id         = azurerm_kubernetes_cluster.this.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.cluster[0].id

  dynamic "enabled_log" {
    for_each = var.enabled_log_categories

    content {
      category = enabled_log.value
    }
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
