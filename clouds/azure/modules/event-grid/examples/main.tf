########################################
# Event Grid Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo  | Use case                                   |
# |--------------------------------------------|----------|--------------------------------------------|
# | Custom topic, webhook subscription (dev)   | < $1     | Dev/test custom event routing              |
# | Custom topic, Service Bus endpoint (prod)  | < $1     | Production reliable event delivery         |
# | System topic for Storage events            | < $1     | React to blob create/delete events         |
#

########################################
# Dev -- custom topic, webhook delivery
########################################

module "eventgrid_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  topic_type   = "custom"
  input_schema = "EventGridSchema"

  subscriptions = [
    {
      name          = "webhook-handler"
      endpoint_type = "webhook"
      endpoint_id   = "https://dev-webhook.example.com/api/events"
      included_event_types = ["All"]
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- custom topic, Service Bus queue delivery
########################################

module "eventgrid_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  topic_type   = "custom"
  input_schema = "CloudEventSchemaV1_0"

  # Restrict publishing to known IP ranges
  inbound_ip_rules = [
    { ip_mask = "203.0.113.0/24", action = "Allow" }
  ]

  subscriptions = [
    {
      name                = "order-events-to-queue"
      endpoint_type       = "servicebus_queue"
      endpoint_id         = module.service_bus.queue_ids["order-processing"]
      included_event_types = ["com.example.orders.created", "com.example.orders.cancelled"]
      subject_begins_with  = "/orders/"
    },
    {
      name                = "all-events-to-eventhub"
      endpoint_type       = "eventhub"
      endpoint_id         = module.event_hub.event_hub_ids["audit-log"]
      included_event_types = ["All"]
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "events-303"
  }
}

########################################
# System topic -- Storage blob events
########################################

module "eventgrid_storage" {
  source = "../"

  name_prefix         = "myapp-storage-events"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  topic_type         = "system"
  source_resource_id = azurerm_storage_account.uploads.id
  system_topic_type  = "Microsoft.Storage.StorageAccounts"

  subscriptions = [
    {
      name                = "process-new-uploads"
      endpoint_type       = "azure_function"
      endpoint_id         = azurerm_linux_function_app.processor.id
      included_event_types = ["Microsoft.Storage.BlobCreated"]
      subject_begins_with  = "/blobServices/default/containers/uploads/"
      subject_ends_with    = ".csv"
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    Purpose     = "storage-event-routing"
  }
}
