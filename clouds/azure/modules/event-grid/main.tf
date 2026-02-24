########################################
# Estimated Monthly Costs (East US)
########################################
#
# Event Grid Topic (Custom):
#   Operations:            $0.60 per million operations (first 100k free)
#   Delivery retries:      included
#   Advanced filtering:    $0.80 per million events
#
# Event Grid System Topic:
#   Events:                $0.60 per million events
#
# Event Subscriptions:     Free (up to 5 per topic; $0.60/M beyond)
#
# Dead letter (Storage):   Storage costs for undelivered events
#
# Typical dev (low volume):           < $1/mo
# Typical prod (1M events/mo):        ~$0.60/mo
# High-volume prod (100M events/mo):  ~$60/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "event-grid"
  })
}

########################################
# Custom Event Grid Topic
########################################

resource "azurerm_eventgrid_topic" "this" {
  count = var.topic_type == "custom" ? 1 : 0

  name                = "${var.name_prefix}-egt"
  resource_group_name = var.resource_group_name
  location            = var.location

  input_schema = var.input_schema

  public_network_access_enabled = length(var.inbound_ip_rules) > 0 ? true : false

  dynamic "inbound_ip_rule" {
    for_each = var.inbound_ip_rules

    content {
      ip_mask = inbound_ip_rule.value.ip_mask
      action  = inbound_ip_rule.value.action
    }
  }

  identity {
    type = "SystemAssigned"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-egt"
  })
}

########################################
# System Event Grid Topic
########################################

resource "azurerm_eventgrid_system_topic" "this" {
  count = var.topic_type == "system" ? 1 : 0

  name                   = "${var.name_prefix}-egst"
  resource_group_name    = var.resource_group_name
  location               = var.location
  source_arm_resource_id = var.source_resource_id
  topic_type             = var.system_topic_type

  identity {
    type = "SystemAssigned"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-egst"
  })
}

########################################
# Event Subscriptions
########################################

resource "azurerm_eventgrid_event_subscription" "this" {
  for_each = { for sub in var.subscriptions : sub.name => sub }

  name  = each.value.name
  scope = var.topic_type == "custom" ? azurerm_eventgrid_topic.this[0].id : azurerm_eventgrid_system_topic.this[0].id

  included_event_types = each.value.included_event_types == ["All"] ? null : each.value.included_event_types

  subject_filter {
    subject_begins_with = each.value.subject_begins_with
    subject_ends_with   = each.value.subject_ends_with
  }

  dynamic "webhook_endpoint" {
    for_each = each.value.endpoint_type == "webhook" ? [1] : []
    content {
      url = each.value.endpoint_id
    }
  }

  dynamic "storage_queue_endpoint" {
    for_each = each.value.endpoint_type == "storage_queue" ? [1] : []
    content {
      storage_account_id = split("/queueServices/default/queues/", each.value.endpoint_id)[0]
      queue_name         = split("/queueServices/default/queues/", each.value.endpoint_id)[1]
    }
  }

  dynamic "eventhub_endpoint_id" {
    for_each = each.value.endpoint_type == "eventhub" ? [each.value.endpoint_id] : []
    content {}
  }

  dynamic "service_bus_queue_endpoint_id" {
    for_each = each.value.endpoint_type == "servicebus_queue" ? [each.value.endpoint_id] : []
    content {}
  }

  dynamic "service_bus_topic_endpoint_id" {
    for_each = each.value.endpoint_type == "servicebus_topic" ? [each.value.endpoint_id] : []
    content {}
  }

  dynamic "azure_function_endpoint" {
    for_each = each.value.endpoint_type == "azure_function" ? [1] : []
    content {
      function_id = each.value.endpoint_id
    }
  }
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "custom_topic" {
  count = var.log_analytics_workspace_id != null && var.topic_type == "custom" ? 1 : 0

  name                       = "${var.name_prefix}-egt-diag"
  target_resource_id         = azurerm_eventgrid_topic.this[0].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "DeliveryFailures"
  }

  enabled_log {
    category = "PublishFailures"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

resource "azurerm_monitor_diagnostic_setting" "system_topic" {
  count = var.log_analytics_workspace_id != null && var.topic_type == "system" ? 1 : 0

  name                       = "${var.name_prefix}-egst-diag"
  target_resource_id         = azurerm_eventgrid_system_topic.this[0].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "DeliveryFailures"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
