########################################
# Event Hubs Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo  | Use case                                    |
# |--------------------------------------------|----------|---------------------------------------------|
# | Standard 1 TU, single hub (dev)            | ~$22     | Dev/test event streaming                    |
# | Standard 2 TU, auto-inflate, multi-hub     | ~$44     | Production telemetry and event streaming    |
# | Standard 4 TU, zone-redundant (HA prod)    | ~$88     | HA production, zone-resilient streaming     |
#

########################################
# Dev -- Standard, single event hub, no consumer groups
########################################

module "eventhub_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku              = "Standard"
  throughput_units = 1

  event_hubs = [
    {
      name              = "telemetry"
      partition_count   = 2
      message_retention = 1
      consumer_groups   = ["app-consumer"]
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- auto-inflate, multiple hubs, SAS rule
########################################

module "eventhub_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku                  = "Standard"
  throughput_units     = 2
  auto_inflate_enabled = true
  max_throughput_units = 20

  event_hubs = [
    {
      name              = "telemetry"
      partition_count   = 8
      message_retention = 7
      consumer_groups   = ["analytics-service", "monitoring-service"]
    },
    {
      name              = "user-events"
      partition_count   = 4
      message_retention = 3
      consumer_groups   = ["audit-service", "recommendation-engine"]
    }
  ]

  # Namespace-level SAS rule for legacy apps that can't use managed identity
  authorization_rules = [
    {
      name   = "telemetry-sender"
      listen = false
      send   = true
      manage = false
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "data-789"
  }
}

########################################
# HA Production -- zone-redundant, high partition count
########################################

module "eventhub_ha" {
  source = "../"

  name_prefix         = "myapp-ha"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku              = "Standard"
  throughput_units = 4
  zone_redundant   = true

  event_hubs = [
    {
      name              = "critical-events"
      partition_count   = 32 # High partition count for parallel processing
      message_retention = 7
      consumer_groups   = ["primary-processor", "audit-processor", "replay-processor"]
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    Tier        = "critical"
  }
}
