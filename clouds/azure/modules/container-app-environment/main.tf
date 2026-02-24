########################################
# Estimated Monthly Costs (East US)
########################################
#
# Container App Environment:
#   Consumption plan: $0/mo (the environment itself is free)
#   Workload profiles: $0/mo for the environment, costs come from profiles
#
# Log Analytics Workspace (if created by this module):
#   Ingestion: ~$2.76/GB
#   Retention: first 31 days free, then ~$0.10/GB/mo
#   Typical dev:  ~$5-15/mo
#   Typical prod: ~$20-80/mo depending on container count and log volume
#
# VNet integration:
#   No additional cost for VNet integration itself
#   Standard VNet/subnet costs apply (free for the subnet)
#
# Total (environment only, no container apps):
#   Without Log Analytics: $0/mo
#   With Log Analytics:    ~$5-80/mo depending on log volume
#
# Note: Container App compute costs are separate -- see container-app module.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "container-app-environment"
  })

  # Use provided Log Analytics workspace or create one
  log_analytics_workspace_id = var.log_analytics_workspace_id != null ? var.log_analytics_workspace_id : (
    length(azurerm_log_analytics_workspace.this) > 0 ? azurerm_log_analytics_workspace.this[0].id : null
  )
}

########################################
# Log Analytics Workspace (optional)
########################################
# Created only when no external workspace ID is provided.
# Container Apps require Log Analytics for system and app logs.

resource "azurerm_log_analytics_workspace" "this" {
  count = var.log_analytics_workspace_id == null ? 1 : 0

  name                = "${var.name_prefix}-cae-logs"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku               = "PerGB2018"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-cae-logs"
  })
}

########################################
# Container App Environment
########################################
# The managed environment that hosts Container Apps. Equivalent to
# an ECS Cluster in AWS -- provides the runtime platform, networking
# boundary, and shared logging for all Container Apps within it.

resource "azurerm_container_app_environment" "this" {
  name                = "${var.name_prefix}-cae"
  resource_group_name = var.resource_group_name
  location            = var.location

  log_analytics_workspace_id = local.log_analytics_workspace_id

  infrastructure_subnet_id       = var.infrastructure_subnet_id
  internal_load_balancer_enabled = var.internal_load_balancer_enabled
  zone_redundancy_enabled        = var.zone_redundancy_enabled

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-cae"
  })
}
