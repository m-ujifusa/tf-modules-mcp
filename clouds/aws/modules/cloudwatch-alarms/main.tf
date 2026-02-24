########################################
# CloudWatch Alarms Module
########################################
#
# Approximate monthly costs (us-east-1):
#   Standard alarm:          $0.10/alarm/mo
#   High-resolution alarm:   $0.30/alarm/mo
#   Composite alarm:         $0.50/alarm/mo
#   SNS notifications:       ~$0.50/million
#   Typical (10 alarms):     ~$1.50/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cloudwatch-alarms"
  })
}

########################################
# SNS Topic for Alarm Notifications
########################################

resource "aws_sns_topic" "alarms" {
  count = var.create_sns_topic ? 1 : 0

  name              = "${var.name_prefix}-alarms"
  kms_master_key_id = var.kms_key_id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-alarms"
  })
}

resource "aws_sns_topic_subscription" "email" {
  for_each = var.create_sns_topic ? toset(var.alarm_email_addresses) : toset([])

  topic_arn = aws_sns_topic.alarms[0].arn
  protocol  = "email"
  endpoint  = each.value
}

########################################
# Metric Alarms
########################################

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = { for a in var.metric_alarms : a.alarm_name => a }

  alarm_name          = "${var.name_prefix}-${each.key}"
  alarm_description   = lookup(each.value, "description", each.key)
  comparison_operator = each.value.comparison_operator
  evaluation_periods  = lookup(each.value, "evaluation_periods", 2)
  metric_name         = lookup(each.value, "metric_name", null)
  namespace           = lookup(each.value, "namespace", null)
  period              = lookup(each.value, "period", 300)
  statistic           = lookup(each.value, "statistic", "Average")
  threshold           = each.value.threshold
  unit                = lookup(each.value, "unit", null)

  dimensions              = lookup(each.value, "dimensions", {})
  treat_missing_data      = lookup(each.value, "treat_missing_data", "missing")
  datapoints_to_alarm     = lookup(each.value, "datapoints_to_alarm", null)

  alarm_actions             = concat(
    var.create_sns_topic ? [aws_sns_topic.alarms[0].arn] : [],
    lookup(each.value, "alarm_actions", []),
    var.additional_alarm_actions
  )
  ok_actions                = concat(
    var.create_sns_topic ? [aws_sns_topic.alarms[0].arn] : [],
    lookup(each.value, "ok_actions", []),
    var.additional_ok_actions
  )
  insufficient_data_actions = []

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.key}"
  })
}

########################################
# Composite Alarms
########################################

resource "aws_cloudwatch_composite_alarm" "this" {
  for_each = { for a in var.composite_alarms : a.alarm_name => a }

  alarm_name        = "${var.name_prefix}-${each.key}"
  alarm_description = lookup(each.value, "description", each.key)
  alarm_rule        = each.value.alarm_rule

  alarm_actions = concat(
    var.create_sns_topic ? [aws_sns_topic.alarms[0].arn] : [],
    var.additional_alarm_actions
  )
  ok_actions = concat(
    var.create_sns_topic ? [aws_sns_topic.alarms[0].arn] : [],
    var.additional_ok_actions
  )

  tags = local.common_tags
}
