########################################
# Service Bus Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo  | Use case                                   |
# |--------------------------------------------|----------|--------------------------------------------|
# | Standard SKU, single queue (dev)           | ~$10     | Dev/test async messaging                   |
# | Standard SKU, topics + subscriptions (prod)| ~$25     | Fan-out pub/sub messaging                  |
# | Premium SKU 1MU, zone-redundant (HA prod)  | ~$677    | Dedicated, VNet-isolated, high throughput  |
#

########################################
# Dev -- Standard, single queue
########################################

module "sb_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku = "Standard"

  queues = [
    {
      name               = "orders"
      max_size_mb        = 1024
      max_delivery_count = 5
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- Standard, topics with subscriptions
########################################

module "sb_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku = "Standard"

  queues = [
    {
      name                                       = "order-processing"
      max_size_mb                                = 5120
      default_message_ttl                        = "P7D"
      lock_duration                              = "PT5M"
      max_delivery_count                         = 10
      enable_dead_lettering_on_message_expiration = true
      requires_duplicate_detection               = true
    }
  ]

  topics = [
    {
      name                = "order-events"
      max_size_mb         = 5120
      default_message_ttl = "P14D"
      subscriptions = [
        {
          name               = "inventory-service"
          max_delivery_count = 10
        },
        {
          name               = "notification-service"
          max_delivery_count = 5
        },
        {
          name               = "analytics-service"
          max_delivery_count = 3
          dead_lettering_on_message_expiration = false
        }
      ]
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "messaging-202"
  }
}

########################################
# HA Premium -- dedicated, zone-redundant
########################################

module "sb_premium" {
  source = "../"

  name_prefix         = "myapp-premium"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku            = "Premium"
  capacity       = 1       # 1 messaging unit
  zone_redundant = true    # Cross-zone replication

  queues = [
    {
      name               = "critical-orders"
      max_size_mb        = 81920 # Premium supports up to 80 GB
      requires_session   = true  # FIFO per session
      max_delivery_count = 10
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    Tier        = "critical"
  }
}
