########################################
# Estimated Monthly Costs (East US)
########################################
#
# Event Hubs Namespace:
#   Basic SKU (1 TU):      ~$11/mo (1 million events/TU included)
#   Standard SKU (1 TU):   ~$22/mo + $0.028/million additional events
#   Premium SKU (1 PU):    ~$660/mo (dedicated, VNet support)
#
# Throughput Units (Standard): ~$22/TU/mo
# Auto-inflate: scales TUs automatically up to max_throughput_units
#
# Capture (to Storage/ADLS):  +$0.08/hr per namespace when enabled
# Event Retention (Standard): 1 day free, up to 7 days
# Event Retention (Premium):  up to 90 days
#
# Typical dev (Standard, 1 TU):        ~$22/mo
# Typical prod (Standard, 2 TU):       ~$44/mo
# High-volume prod (Standard, 10 TU):  ~$220/mo
# Isolated (Premium, 1 PU):            ~$660/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "event-hub"
  })

  # Flatten consumer groups across all event hubs
  consumer_groups = merge([
    for hub in var.event_hubs : {
      for cg in hub.consumer_groups : "${hub.name}/${cg}" => {
        hub_name = hub.name
        cg_name  = cg
      }
    }
  ]...)
}

########################################
# Event Hubs Namespace
########################################

resource "azurerm_eventhub_namespace" "this" {
  name                = "${var.name_prefix}-ehns"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku      = var.sku
  capacity = var.throughput_units

  auto_inflate_enabled     = var.auto_inflate_enabled
  maximum_throughput_units = var.auto_inflate_enabled ? var.max_throughput_units : null

  zone_redundant = var.zone_redundant

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-ehns"
  })
}

########################################
# Event Hubs
########################################

resource "azurerm_eventhub" "this" {
  for_each = { for hub in var.event_hubs : hub.name => hub }

  name              = each.value.name
  namespace_name    = azurerm_eventhub_namespace.this.name
  resource_group_name = var.resource_group_name

  partition_count   = each.value.partition_count
  message_retention = each.value.message_retention
}

########################################
# Consumer Groups
########################################

resource "azurerm_eventhub_consumer_group" "this" {
  for_each = local.consumer_groups

  name                = each.value.cg_name
  namespace_name      = azurerm_eventhub_namespace.this.name
  eventhub_name       = azurerm_eventhub.this[each.value.hub_name].name
  resource_group_name = var.resource_group_name
}

########################################
# Namespace Authorization Rules
########################################

resource "azurerm_eventhub_namespace_authorization_rule" "this" {
  for_each = { for rule in var.authorization_rules : rule.name => rule }

  name                = each.value.name
  namespace_name      = azurerm_eventhub_namespace.this.name
  resource_group_name = var.resource_group_name

  listen = each.value.listen
  send   = each.value.send
  manage = each.value.manage
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-ehns-diag"
  target_resource_id         = azurerm_eventhub_namespace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "ArchiveLogs"
  }

  enabled_log {
    category = "OperationalLogs"
  }

  enabled_log {
    category = "AutoScaleLogs"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
