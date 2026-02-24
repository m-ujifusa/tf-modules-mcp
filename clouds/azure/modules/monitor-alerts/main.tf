########################################
# Estimated Monthly Costs (East US)
########################################
#
# Action Groups:         Free
#
# Metric Alerts:
#   Static threshold:    $0.10/alert rule/mo
#   Dynamic threshold:   $0.25/alert rule/mo
#
# Log Alerts (KQL-based):
#   Per rule/mo:         $1.50 (up to 1000 queries/mo included)
#   Additional queries:  $0.002/query
#
# Activity Log Alerts:  Free
#
# Notification costs:
#   Email:               Free (up to 1,000/mo per action group)
#   SMS:                 $0.016/message
#   Webhook:             Free (up to 1,500 calls/mo)
#   Voice call:          $0.25/call
#
# Typical dev (5 metric alerts):    ~$0.50/mo
# Typical prod (20 mixed alerts):   ~$5-10/mo + notification costs
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "monitor-alerts"
  })
}

########################################
# Action Group
########################################
#
# An action group defines who to notify and how when an alert fires.
# Shared across all alert rules in this module.
#

resource "azurerm_monitor_action_group" "this" {
  name                = "${var.name_prefix}-ag"
  resource_group_name = var.resource_group_name
  short_name          = substr(replace(var.name_prefix, "-", ""), 0, 12)

  dynamic "email_receiver" {
    for_each = var.email_receivers

    content {
      name                    = email_receiver.value.name
      email_address           = email_receiver.value.email_address
      use_common_alert_schema = true
    }
  }

  dynamic "webhook_receiver" {
    for_each = var.webhook_receivers

    content {
      name                    = webhook_receiver.value.name
      service_uri             = webhook_receiver.value.service_uri
      use_common_alert_schema = true
    }
  }

  dynamic "sms_receiver" {
    for_each = var.sms_receivers

    content {
      name         = sms_receiver.value.name
      country_code = sms_receiver.value.country_code
      phone_number = sms_receiver.value.phone_number
    }
  }

  tags = local.common_tags
}

########################################
# Metric Alert Rules
########################################

resource "azurerm_monitor_metric_alert" "this" {
  for_each = { for r in var.metric_alerts : r.name => r }

  name                = "${var.name_prefix}-${each.value.name}"
  resource_group_name = var.resource_group_name
  scopes              = each.value.scopes
  description         = each.value.description
  severity            = each.value.severity
  frequency           = each.value.frequency
  window_size         = each.value.window_size
  enabled             = each.value.enabled

  criteria {
    metric_namespace = each.value.metric_namespace
    metric_name      = each.value.metric_name
    aggregation      = each.value.aggregation
    operator         = each.value.operator
    threshold        = each.value.threshold
  }

  action {
    action_group_id = azurerm_monitor_action_group.this.id
  }

  tags = local.common_tags
}

########################################
# Log Alert Rules (KQL-based)
########################################

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "this" {
  for_each = { for r in var.log_alerts : r.name => r }

  name                = "${var.name_prefix}-${each.value.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  description         = each.value.description
  severity            = each.value.severity
  enabled             = each.value.enabled

  scopes                  = each.value.scopes
  evaluation_frequency    = each.value.evaluation_frequency
  window_duration         = each.value.window_duration

  criteria {
    query                   = each.value.query
    time_aggregation_method = each.value.aggregation_method
    threshold               = each.value.threshold
    operator                = each.value.operator
  }

  action {
    action_groups = [azurerm_monitor_action_group.this.id]
  }

  tags = local.common_tags
}

########################################
# Activity Log Alerts (free)
########################################

resource "azurerm_monitor_activity_log_alert" "this" {
  for_each = { for r in var.activity_log_alerts : r.name => r }

  name                = "${var.name_prefix}-${each.value.name}"
  resource_group_name = var.resource_group_name
  scopes              = each.value.scopes
  description         = each.value.description
  enabled             = each.value.enabled

  criteria {
    category       = each.value.category
    operation_name = each.value.operation_name
    level          = each.value.level
  }

  action {
    action_group_id = azurerm_monitor_action_group.this.id
  }

  tags = local.common_tags
}
