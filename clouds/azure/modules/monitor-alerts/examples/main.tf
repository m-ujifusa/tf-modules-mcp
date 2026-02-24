########################################
# Monitor Alerts Module -- Example Configurations
########################################
#
# All examples below use a single action group (email + webhook).
#
# Severity levels: 0=Critical, 1=Error, 2=Warning, 3=Informational, 4=Verbose
#
# Common metric namespaces:
#   Microsoft.ContainerService/managedClusters  -- AKS
#   Microsoft.Web/sites                          -- App Service / Function App
#   Microsoft.Sql/servers/databases             -- Azure SQL
#   Microsoft.Cache/Redis                        -- Redis Cache
#   Microsoft.Storage/storageAccounts           -- Storage Account
#

########################################
# AKS cluster alerts
########################################

module "alerts_aks" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  email_receivers = [
    {
      name          = "oncall"
      email_address = "oncall@example.com"
    }
  ]

  webhook_receivers = [
    {
      name        = "pagerduty"
      service_uri = "https://events.pagerduty.com/integration/xxxxx/enqueue"
    }
  ]

  metric_alerts = [
    {
      name             = "aks-cpu-high"
      description      = "AKS node CPU utilization above 85%"
      scopes           = [module.aks.cluster_id]
      severity         = 2
      metric_namespace = "Microsoft.ContainerService/managedClusters"
      metric_name      = "node_cpu_usage_percentage"
      aggregation      = "Average"
      operator         = "GreaterThan"
      threshold        = 85
      frequency        = "PT5M"
      window_size      = "PT15M"
    },
    {
      name             = "aks-memory-high"
      description      = "AKS node memory utilization above 90%"
      scopes           = [module.aks.cluster_id]
      severity         = 1
      metric_namespace = "Microsoft.ContainerService/managedClusters"
      metric_name      = "node_memory_working_set_percentage"
      aggregation      = "Average"
      operator         = "GreaterThan"
      threshold        = 90
      frequency        = "PT5M"
      window_size      = "PT15M"
    },
    {
      name             = "aks-pod-failed"
      description      = "AKS pods in failed state"
      scopes           = [module.aks.cluster_id]
      severity         = 1
      metric_namespace = "Microsoft.ContainerService/managedClusters"
      metric_name      = "kube_pod_status_phase"
      aggregation      = "Average"
      operator         = "GreaterThan"
      threshold        = 0
      frequency        = "PT5M"
      window_size      = "PT5M"
    }
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# SQL Database alerts
########################################

module "alerts_sql" {
  source = "../"

  name_prefix         = "myapp-sql"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  email_receivers = [
    {
      name          = "dba-team"
      email_address = "dba@example.com"
    }
  ]

  metric_alerts = [
    {
      name             = "sql-cpu-high"
      description      = "SQL Database CPU above 80%"
      scopes           = [module.sql.database_id]
      severity         = 2
      metric_namespace = "Microsoft.Sql/servers/databases"
      metric_name      = "cpu_percent"
      aggregation      = "Average"
      operator         = "GreaterThan"
      threshold        = 80
    },
    {
      name             = "sql-storage-high"
      description      = "SQL Database storage usage above 90%"
      scopes           = [module.sql.database_id]
      severity         = 1
      metric_namespace = "Microsoft.Sql/servers/databases"
      metric_name      = "storage_percent"
      aggregation      = "Maximum"
      operator         = "GreaterThan"
      threshold        = 90
    }
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# Security / activity log alerts (free)
########################################

module "alerts_security" {
  source = "../"

  name_prefix         = "myapp-security"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  email_receivers = [
    {
      name          = "security-team"
      email_address = "security@example.com"
    }
  ]

  activity_log_alerts = [
    {
      name           = "key-vault-delete"
      description    = "Alert when a Key Vault is deleted"
      scopes         = ["/subscriptions/${var.subscription_id}"]
      category       = "Administrative"
      operation_name = "Microsoft.KeyVault/vaults/delete"
      level          = "Critical"
    },
    {
      name           = "role-assignment-created"
      description    = "Alert on new RBAC role assignments"
      scopes         = ["/subscriptions/${var.subscription_id}"]
      category       = "Administrative"
      operation_name = "Microsoft.Authorization/roleAssignments/write"
      level          = "Informational"
    }
  ]

  tags = {
    Environment = "production"
  }
}
