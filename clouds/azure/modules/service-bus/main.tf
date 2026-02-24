########################################
# Estimated Monthly Costs (East US)
########################################
#
# Service Bus Namespace:
#   Basic SKU:             ~$0.10/mo (10 million operations included)
#   Standard SKU:          ~$10/mo + $0.014/million ops after 12.5M
#   Premium SKU (1 MU):   ~$677/mo (dedicated resources, VNet support)
#   Premium SKU (2 MU):   ~$1,354/mo
#
# Note: Premium is required for VNet integration, private endpoints,
# and message sizes > 256 KB (up to 100 MB).
#
# Basic SKU: queues only (no topics/subscriptions)
# Standard SKU: queues + topics/subscriptions
#
# Typical dev (Standard):            ~$10/mo
# Typical prod (Standard, moderate): ~$25-50/mo
# Prod with isolation (Premium 1MU): ~$677/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "service-bus"
  })
}

########################################
# Service Bus Namespace
########################################

resource "azurerm_servicebus_namespace" "this" {
  name                = "${var.name_prefix}-sb"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku = var.sku

  # Premium-only settings
  capacity       = var.sku == "Premium" ? var.capacity : null
  zone_redundant = var.sku == "Premium" ? var.zone_redundant : null

  # Force managed identity auth — disable local (SAS key) auth
  local_auth_enabled = false

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-sb"
  })
}

########################################
# Queues
########################################

resource "azurerm_servicebus_queue" "this" {
  for_each = { for q in var.queues : q.name => q }

  name         = each.value.name
  namespace_id = azurerm_servicebus_namespace.this.id

  max_size_in_megabytes                    = each.value.max_size_mb
  default_message_ttl                      = each.value.default_message_ttl
  lock_duration                            = each.value.lock_duration
  max_delivery_count                       = each.value.max_delivery_count
  dead_lettering_on_message_expiration     = each.value.enable_dead_lettering_on_message_expiration
  requires_duplicate_detection             = each.value.requires_duplicate_detection
  requires_session                         = each.value.requires_session
}

########################################
# Topics
########################################

resource "azurerm_servicebus_topic" "this" {
  for_each = { for t in var.topics : t.name => t }

  name         = each.value.name
  namespace_id = azurerm_servicebus_namespace.this.id

  max_size_in_megabytes        = each.value.max_size_mb
  default_message_ttl          = each.value.default_message_ttl
  requires_duplicate_detection = each.value.requires_duplicate_detection
}

########################################
# Subscriptions
########################################

locals {
  # Flatten topic subscriptions into a map keyed by "topic-subscription"
  subscriptions = merge([
    for t in var.topics : {
      for s in t.subscriptions : "${t.name}/${s.name}" => merge(s, { topic_name = t.name })
    }
  ]...)
}

resource "azurerm_servicebus_subscription" "this" {
  for_each = local.subscriptions

  name     = each.value.name
  topic_id = azurerm_servicebus_topic.this[each.value.topic_name].id

  max_delivery_count                    = each.value.max_delivery_count
  forward_to                            = each.value.forward_to
  dead_lettering_on_message_expiration  = each.value.dead_lettering_on_message_expiration
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-sb-diag"
  target_resource_id         = azurerm_servicebus_namespace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "OperationalLogs"
  }

  enabled_log {
    category = "VNetAndIPFilteringLogs"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
