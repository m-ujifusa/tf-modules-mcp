########################################
# Estimated Monthly Costs (East US)
########################################
#
# Log Analytics Workspace:
#   Data ingestion (Pay-As-You-Go): $2.30/GB ingested
#   Data retention:
#     First 31 days:   Free
#     Days 32-730:     $0.10/GB/day
#     After 730 days:  $0.10/GB/month (archive tier)
#
#   Commitment tiers (lower per-GB cost at volume):
#     100 GB/day:  $196/day (~$0.196/GB)
#     200 GB/day:  $364/day (~$0.182/GB)
#
# Application Insights (optional):
#   Classic: $2.30/GB ingested (same as workspace)
#   Workspace-based: billed via workspace above
#
# Typical small env (5 GB/day ingestion):        ~$345/mo
# Typical prod (20 GB/day, 90-day retention):    ~$1,380/mo
# With long-term archival (365 days):            add ~$10/GB archived
#
# Cost tip: Use data collection rules (DCRs) to filter noisy sources before ingestion.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "log-analytics"
  })
}

########################################
# Log Analytics Workspace
########################################

resource "azurerm_log_analytics_workspace" "this" {
  name                = "${var.name_prefix}-law"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku               = var.sku
  retention_in_days = var.retention_days

  # Daily data cap (null = unlimited)
  daily_quota_gb = var.daily_quota_gb

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-law"
  })
}

########################################
# Application Insights (optional)
########################################
#
# When enabled, creates a workspace-based Application Insights component
# that sends telemetry to this Log Analytics workspace.
# Use the instrumentation_key or connection_string output in application config.
#

resource "azurerm_application_insights" "this" {
  count = var.enable_application_insights ? 1 : 0

  name                = "${var.name_prefix}-appi"
  resource_group_name = var.resource_group_name
  location            = var.location

  workspace_id     = azurerm_log_analytics_workspace.this.id
  application_type = var.application_insights_type

  retention_in_days = var.retention_days

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-appi"
  })
}

########################################
# Saved Searches (optional)
########################################

resource "azurerm_log_analytics_saved_search" "this" {
  for_each = { for s in var.saved_searches : s.name => s }

  name                       = each.value.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id
  category                   = each.value.category
  display_name               = each.value.display_name
  query                      = each.value.query
}
