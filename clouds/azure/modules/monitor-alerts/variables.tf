########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Alert rules: '<name_prefix>-<alert_name>', action group: '<name_prefix>-ag'."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group where alert rules and the action group will be created."
  type        = string
}

variable "location" {
  description = "Azure region. Required for log query alert rules."
  type        = string
}

########################################
# Action Group (Notification Targets)
########################################

variable "email_receivers" {
  description = "List of email notification targets for the action group."
  type = list(object({
    name          = string
    email_address = string
  }))
  default = []
}

variable "webhook_receivers" {
  description = "List of webhook notification targets (e.g., PagerDuty, Opsgenie, Slack via webhook)."
  type = list(object({
    name        = string
    service_uri = string
  }))
  default = []
}

variable "sms_receivers" {
  description = "List of SMS notification targets."
  type = list(object({
    name         = string
    country_code = string
    phone_number = string
  }))
  default = []
}

########################################
# Metric Alert Rules
########################################

variable "metric_alerts" {
  description = "List of metric-based alert rules. Metric alerts are cheaper and lower-latency than log alerts. Use for CPU, memory, error rate, and other built-in resource metrics."
  type = list(object({
    name             = string
    description      = optional(string, "")
    scopes           = list(string)
    severity         = optional(number, 2)
    frequency        = optional(string, "PT5M")
    window_size      = optional(string, "PT15M")
    enabled          = optional(bool, true)
    metric_namespace = string
    metric_name      = string
    aggregation      = string
    operator         = string
    threshold        = number
  }))
  default = []
}

########################################
# Log Alert Rules (KQL)
########################################

variable "log_alerts" {
  description = "List of KQL-based log query alert rules. Use for application errors, slow queries, and custom business metrics that require joining multiple tables."
  type = list(object({
    name                 = string
    description          = optional(string, "")
    scopes               = list(string)
    severity             = optional(number, 2)
    enabled              = optional(bool, true)
    evaluation_frequency = optional(string, "PT5M")
    window_duration      = optional(string, "PT15M")
    query                = string
    aggregation_method   = optional(string, "Count")
    threshold            = number
    operator             = optional(string, "GreaterThan")
  }))
  default = []
}

########################################
# Activity Log Alerts
########################################

variable "activity_log_alerts" {
  description = "List of activity log alert rules. Free. Use for security events: role assignments, policy changes, resource deletions, service health events."
  type = list(object({
    name           = string
    description    = optional(string, "")
    scopes         = list(string)
    enabled        = optional(bool, true)
    category       = optional(string, "Administrative")
    operation_name = optional(string, null)
    level          = optional(string, "Warning")
  }))
  default = []
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module-managed tags."
  type        = map(string)
  default     = {}
}
