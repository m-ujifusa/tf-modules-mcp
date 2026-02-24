########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where resources will be created."
  type        = string
}

variable "location" {
  description = "Azure region for all resources (e.g., 'eastus', 'westeurope')."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the AKS cluster. Azure supports N-2 minor versions. Check `az aks get-versions --location <region>` for availability."
  type        = string
  default     = "1.31"
}

########################################
# Cluster Tier
########################################
#
# | Tier     | SLA    | Cost/mo | Use Case                                   |
# |----------|--------|---------|---------------------------------------------|
# | Free     | None   | $0      | Dev, testing, learning                      |
# | Standard | 99.95% | ~$73    | Production (multi-AZ recommended)           |
# | Premium  | 99.99% | ~$146   | Mission-critical, long-term support (LTS)   |
#

variable "sku_tier" {
  description = "AKS pricing tier. Free (no SLA), Standard (99.95% SLA), or Premium (99.99% SLA + LTS)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Free", "Standard", "Premium"], var.sku_tier)
    error_message = "Must be Free, Standard, or Premium."
  }
}

########################################
# Networking
########################################

variable "subnet_id" {
  description = "Subnet ID for the default (system) node pool. Should be a private subnet from the vnet module."
  type        = string
}

variable "network_plugin" {
  description = "Network plugin: 'azure' (Azure CNI -- pods get VNet IPs) or 'kubenet' (basic overlay, cheaper). Azure CNI is recommended for production."
  type        = string
  default     = "azure"

  validation {
    condition     = contains(["azure", "kubenet", "none"], var.network_plugin)
    error_message = "Must be azure, kubenet, or none."
  }
}

variable "network_policy" {
  description = "Network policy engine: 'azure' (Azure-native), 'calico' (more features), or null (no network policies)."
  type        = string
  default     = "azure"

  validation {
    condition     = var.network_policy == null || contains(["azure", "calico"], var.network_policy)
    error_message = "Must be azure, calico, or null."
  }
}

variable "service_cidr" {
  description = "CIDR for Kubernetes services. Must not overlap with VNet address space."
  type        = string
  default     = "172.16.0.0/16"
}

variable "dns_service_ip" {
  description = "IP address for Kubernetes DNS service. Must be within the service CIDR."
  type        = string
  default     = "172.16.0.10"
}

variable "outbound_type" {
  description = "Outbound routing: 'loadBalancer' (default, uses Standard LB), 'userDefinedRouting' (use with Azure Firewall/NVA), 'managedNATGateway', or 'userAssignedNATGateway'."
  type        = string
  default     = "loadBalancer"

  validation {
    condition     = contains(["loadBalancer", "userDefinedRouting", "managedNATGateway", "userAssignedNATGateway"], var.outbound_type)
    error_message = "Must be loadBalancer, userDefinedRouting, managedNATGateway, or userAssignedNATGateway."
  }
}

########################################
# API Server Access
########################################

variable "private_cluster_enabled" {
  description = "Enable private cluster -- API server is only accessible within the VNet. Requires VPN/bastion for kubectl access."
  type        = bool
  default     = false
}

variable "api_server_authorized_ip_ranges" {
  description = "CIDR ranges allowed to reach the API server when the cluster is public. Empty list allows all. Restrict to your IP/VPN CIDR in production."
  type        = list(string)
  default     = []
}

########################################
# System Node Pool
########################################

variable "system_node_pool_vm_size" {
  description = "VM size for system node pool. Runs system pods (CoreDNS, metrics-server). Standard_D2s_v5 (2 vCPU, 8 GB) is a good default."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "system_node_pool_node_count" {
  description = "Initial number of nodes in the system pool. Ignored when autoscaling is enabled."
  type        = number
  default     = 2
}

variable "system_node_pool_enable_autoscaling" {
  description = "Enable cluster autoscaler for the system node pool."
  type        = bool
  default     = true
}

variable "system_node_pool_min_count" {
  description = "Minimum node count for autoscaler."
  type        = number
  default     = 1
}

variable "system_node_pool_max_count" {
  description = "Maximum node count for autoscaler."
  type        = number
  default     = 5
}

variable "system_node_pool_os_disk_size_gb" {
  description = "OS disk size in GB for system nodes."
  type        = number
  default     = 50
}

variable "system_node_pool_os_disk_type" {
  description = "OS disk type: Managed (Standard SSD), Ephemeral (uses VM cache, faster but limited sizes)."
  type        = string
  default     = "Managed"

  validation {
    condition     = contains(["Managed", "Ephemeral"], var.system_node_pool_os_disk_type)
    error_message = "Must be Managed or Ephemeral."
  }
}

variable "availability_zones" {
  description = "Availability zones for the system node pool. Use [1, 2, 3] for production HA."
  type        = list(string)
  default     = ["1", "2", "3"]
}

########################################
# Identity & RBAC
########################################

variable "enable_azure_rbac" {
  description = "Enable Azure AD RBAC for Kubernetes authorization. Allows using Azure AD groups for cluster access control."
  type        = bool
  default     = true
}

variable "tenant_id" {
  description = "Azure AD tenant ID for RBAC integration. If null, uses the current tenant."
  type        = string
  default     = null
}

variable "enable_workload_identity" {
  description = "Enable OIDC issuer and workload identity. Required for Azure AD workload identity (the Azure equivalent of AWS IRSA)."
  type        = bool
  default     = true
}

########################################
# Monitoring
########################################

variable "enable_monitoring" {
  description = "Enable Container Insights via Log Analytics. Creates a Log Analytics workspace and sends container logs and metrics."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Number of days to retain logs in Log Analytics. First 31 days are free. Common values: 30 (dev), 60 (staging), 90 (production)."
  type        = number
  default     = 30

  validation {
    condition     = var.log_retention_days >= 30 && var.log_retention_days <= 730
    error_message = "Must be between 30 and 730 days."
  }
}

variable "enabled_log_categories" {
  description = "AKS control plane log categories to send to Log Analytics. Similar to EKS log types (api, audit, controllerManager, scheduler)."
  type        = list(string)
  default     = ["kube-apiserver", "kube-audit", "kube-controller-manager", "kube-scheduler", "cluster-autoscaler"]

  validation {
    condition = alltrue([
      for c in var.enabled_log_categories : contains([
        "kube-apiserver", "kube-audit", "kube-audit-admin", "kube-controller-manager",
        "kube-scheduler", "cluster-autoscaler", "cloud-controller-manager", "guard", "csi-azuredisk-controller",
        "csi-azurefile-controller", "csi-snapshot-controller"
      ], c)
    ])
    error_message = "Invalid log category. Valid: kube-apiserver, kube-audit, kube-audit-admin, kube-controller-manager, kube-scheduler, cluster-autoscaler, cloud-controller-manager, guard, csi-azuredisk-controller, csi-azurefile-controller, csi-snapshot-controller."
  }
}

########################################
# Upgrades
########################################

variable "automatic_upgrade_channel" {
  description = "Auto-upgrade channel: 'none', 'patch', 'stable', 'rapid', or 'node-image'."
  type        = string
  default     = "patch"

  validation {
    condition     = contains(["none", "patch", "stable", "rapid", "node-image"], var.automatic_upgrade_channel)
    error_message = "Must be none, patch, stable, rapid, or node-image."
  }
}

variable "maintenance_window" {
  description = "Maintenance window for cluster upgrades. Set null to use Azure defaults."
  type = object({
    frequency   = string
    interval    = number
    day_of_week = optional(string)
    start_time  = optional(string)
    duration    = number
    utc_offset  = optional(string, "+00:00")
  })
  default = null
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
