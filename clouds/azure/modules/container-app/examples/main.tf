########################################
# Container App Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US, Consumption plan, always-on):
#
# | Configuration                        | vCPU  | Memory | Replicas | Cost         |
# |--------------------------------------|-------|--------|----------|--------------|
# | Dev (scale-to-zero, minimal)         | 0.25  | 0.5 Gi | 0-3      | ~$0-8/mo     |
# | Staging (always-on, single replica)  | 0.5   | 1.0 Gi | 1-5      | ~$17/mo      |
# | Prod (always-on, multi-replica, HA)  | 1.0   | 2.0 Gi | 2-10     | ~$65+/mo     |
#
# Free grant: 180,000 vCPU-seconds + 360,000 GiB-seconds per subscription/month.
# Scale-to-zero apps only incur cost when running.
#

########################################
# Dev -- ~$0-8/mo (scale-to-zero)
########################################
# Minimal resources, scales to zero when idle. Great for
# development APIs and testing. No cost when not receiving traffic.

module "app_dev" {
  source = "../"

  name_prefix                  = "myapp-dev"
  resource_group_name          = azurerm_resource_group.example.name
  location                     = azurerm_resource_group.example.location
  container_app_name           = "api"
  container_app_environment_id = module.cae_dev.environment_id

  revision_mode = "Single"

  containers = [
    {
      name   = "api"
      image  = "myacr.azurecr.io/myapp-api:latest"
      cpu    = 0.25
      memory = "0.5Gi"
      env = {
        ASPNETCORE_ENVIRONMENT = "Development"
        LOG_LEVEL              = "Debug"
      }
    }
  ]

  min_replicas = 0
  max_replicas = 3

  ingress = {
    external_enabled = true
    target_port      = 8080
  }

  registries = [
    {
      server   = "myacr.azurecr.io"
      identity = azurerm_user_assigned_identity.acr_pull.id
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$17/mo (always-on)
########################################
# Single replica always running to avoid cold starts. HTTP scaling
# for traffic spikes. Mirrors production configuration.

module "app_staging" {
  source = "../"

  name_prefix                  = "myapp-staging"
  resource_group_name          = azurerm_resource_group.example.name
  location                     = azurerm_resource_group.example.location
  container_app_name           = "api"
  container_app_environment_id = module.cae_staging.environment_id

  revision_mode = "Single"

  containers = [
    {
      name   = "api"
      image  = "myacr.azurecr.io/myapp-api:v1.2.0"
      cpu    = 0.5
      memory = "1Gi"
      env = {
        ASPNETCORE_ENVIRONMENT = "Staging"
        LOG_LEVEL              = "Information"
      }
      secret_env = {
        DATABASE_CONNECTION_STRING = "db-connection-string"
      }
    }
  ]

  min_replicas = 1
  max_replicas = 5

  ingress = {
    external_enabled = true
    target_port      = 8080
    transport        = "auto"
  }

  scaling_rules = [
    {
      name     = "http-scaling"
      type     = "http"
      metadata = { concurrentRequests = "20" }
    }
  ]

  registries = [
    {
      server   = "myacr.azurecr.io"
      identity = azurerm_user_assigned_identity.acr_pull.id
    }
  ]

  secrets = [
    {
      name  = "db-connection-string"
      value = var.database_connection_string
    }
  ]

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$65+/mo (HA, multi-replica)
########################################
# Multiple replicas for high availability. HTTP scaling with
# conservative thresholds. Multiple revision mode for blue-green.

module "app_prod" {
  source = "../"

  name_prefix                  = "myapp-prod"
  resource_group_name          = azurerm_resource_group.example.name
  location                     = azurerm_resource_group.example.location
  container_app_name           = "api"
  container_app_environment_id = module.cae_prod.environment_id

  revision_mode = "Multiple"

  containers = [
    {
      name   = "api"
      image  = "myacr.azurecr.io/myapp-api:v1.2.0"
      cpu    = 1.0
      memory = "2Gi"
      env = {
        ASPNETCORE_ENVIRONMENT = "Production"
        LOG_LEVEL              = "Warning"
      }
      secret_env = {
        DATABASE_CONNECTION_STRING = "db-connection-string"
        REDIS_PASSWORD             = "redis-password"
      }
    }
  ]

  min_replicas = 2
  max_replicas = 10

  ingress = {
    external_enabled = false # Internal only -- fronted by Application Gateway or Front Door
    target_port      = 8080
    transport        = "auto"
    traffic_weight = {
      percentage      = 100
      latest_revision = true
    }
  }

  scaling_rules = [
    {
      name     = "http-scaling"
      type     = "http"
      metadata = { concurrentRequests = "15" }
    }
  ]

  registries = [
    {
      server   = "myacr.azurecr.io"
      identity = azurerm_user_assigned_identity.acr_pull.id
    }
  ]

  secrets = [
    {
      name  = "db-connection-string"
      value = var.database_connection_string
    },
    {
      name  = "redis-password"
      value = var.redis_password
    }
  ]

  enable_managed_identity = true
  identity_type           = "SystemAssigned"

  tags = {
    Environment = "production"
  }
}

########################################
# Background Worker (no ingress) -- ~$17/mo
########################################
# A queue processor with no HTTP ingress. Scales based on
# Azure Storage Queue length using KEDA custom scaler.

module "worker_prod" {
  source = "../"

  name_prefix                  = "myapp-prod"
  resource_group_name          = azurerm_resource_group.example.name
  location                     = azurerm_resource_group.example.location
  container_app_name           = "worker"
  container_app_environment_id = module.cae_prod.environment_id

  revision_mode = "Single"

  containers = [
    {
      name   = "worker"
      image  = "myacr.azurecr.io/myapp-worker:v1.2.0"
      cpu    = 0.5
      memory = "1Gi"
      env = {
        WORKER_MODE = "queue-processor"
      }
      secret_env = {
        QUEUE_CONNECTION_STRING = "queue-connection"
      }
    }
  ]

  # No ingress -- this is a background worker
  ingress = null

  min_replicas = 1
  max_replicas = 5

  scaling_rules = [
    {
      name = "queue-scaling"
      type = "custom"
      metadata = {
        type              = "azure-queue"
        queueName         = "work-items"
        queueLength       = "5"
        connectionFromEnv = "QUEUE_CONNECTION_STRING"
      }
    }
  ]

  registries = [
    {
      server   = "myacr.azurecr.io"
      identity = azurerm_user_assigned_identity.acr_pull.id
    }
  ]

  secrets = [
    {
      name  = "queue-connection"
      value = var.queue_connection_string
    }
  ]

  tags = {
    Environment = "production"
  }
}
