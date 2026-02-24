output "action_group_id" {
  description = "Resource ID of the action group. Reference this in other alert rules outside this module."
  value       = azurerm_monitor_action_group.this.id
}

output "action_group_name" {
  description = "Name of the action group."
  value       = azurerm_monitor_action_group.this.name
}

output "metric_alert_ids" {
  description = "Map of metric alert rule name → resource ID."
  value       = { for k, v in azurerm_monitor_metric_alert.this : k => v.id }
}

output "log_alert_ids" {
  description = "Map of log alert rule name → resource ID."
  value       = { for k, v in azurerm_monitor_scheduled_query_rules_alert_v2.this : k => v.id }
}

output "activity_log_alert_ids" {
  description = "Map of activity log alert rule name → resource ID."
  value       = { for k, v in azurerm_monitor_activity_log_alert.this : k => v.id }
}
