########################################
# Log Analytics Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo     | Use case                                 |
# |--------------------------------------------|-------------|------------------------------------------|
# | 1 GB/day, 30-day retention                | ~$69        | Dev/test observability                   |
# | 5 GB/day, 90-day retention                | ~$367        | Small production                         |
# | 20 GB/day, 90-day retention               | ~$1,380      | Full production with all diagnostics     |
# | With App Insights (web traffic included)  | +telemetry   | Application performance monitoring       |
#

########################################
# Dev -- small cap, 30-day retention
########################################

module "law_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku              = "PerGB2018"
  retention_days   = 30
  daily_quota_gb   = 2  # Cost guard: alert if daily ingest exceeds 2 GB

  enable_application_insights   = true
  application_insights_type     = "web"

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- 90-day retention, App Insights, saved searches
########################################

module "law_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku            = "PerGB2018"
  retention_days = 90
  daily_quota_gb = -1  # Unlimited (monitor via Azure Monitor alert)

  enable_application_insights   = true
  application_insights_type     = "web"

  saved_searches = [
    {
      name         = "failed-requests"
      category     = "Application"
      display_name = "Failed HTTP Requests (5xx)"
      query        = "requests | where resultCode >= 500 | summarize count() by bin(timestamp, 5m), resultCode | order by timestamp desc"
    },
    {
      name         = "slow-queries"
      category     = "Database"
      display_name = "SQL Queries > 1s"
      query        = "AzureDiagnostics | where Category == 'QueryStoreRuntimeStatistics' | where avg_duration_s_d > 1 | project TimeGenerated, avg_duration_s_d, query_hash_s"
    }
  ]

  tags = {
    Environment = "production"
    CostCenter  = "platform-101"
  }
}

########################################
# Reference workspace outputs in other modules
########################################

module "aks" {
  source = "../aks-cluster"

  name_prefix                = "myapp-prod"
  resource_group_name        = azurerm_resource_group.example.name
  location                   = azurerm_resource_group.example.location
  # ... other vars ...

  log_analytics_workspace_id = module.law_prod.workspace_id
}
