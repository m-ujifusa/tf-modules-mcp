########################################
# CloudWatch Log Group Module
########################################
#
# Approximate monthly costs (us-east-1):
#   Ingestion:   $0.50/GB
#   Storage:     $0.03/GB/mo (after free tier)
#   Insights:    $0.005/GB scanned
#   Typical (10GB/mo ingested, 30-day retention): ~$5/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cloudwatch-log-group"
  })
}

########################################
# Log Groups
########################################

resource "aws_cloudwatch_log_group" "this" {
  for_each = toset(var.log_group_names)

  name              = each.value
  retention_in_days = var.retention_in_days
  kms_key_id        = var.kms_key_arn
  skip_destroy      = var.skip_destroy

  tags = merge(local.common_tags, {
    Name = each.value
  })
}

########################################
# Metric Filters
########################################

resource "aws_cloudwatch_log_metric_filter" "this" {
  for_each = { for f in var.metric_filters : f.name => f }

  name           = each.key
  pattern        = each.value.pattern
  log_group_name = each.value.log_group_name

  metric_transformation {
    name          = each.value.metric_name
    namespace     = each.value.metric_namespace
    value         = lookup(each.value, "metric_value", "1")
    default_value = lookup(each.value, "default_value", null)
    unit          = lookup(each.value, "unit", "Count")
  }

  depends_on = [aws_cloudwatch_log_group.this]
}

########################################
# Subscription Filters (Kinesis / Lambda)
########################################

resource "aws_cloudwatch_log_subscription_filter" "this" {
  for_each = { for f in var.subscription_filters : f.name => f }

  name            = each.key
  log_group_name  = each.value.log_group_name
  filter_pattern  = lookup(each.value, "filter_pattern", "")
  destination_arn = each.value.destination_arn
  distribution    = lookup(each.value, "distribution", "ByLogStream")

  depends_on = [aws_cloudwatch_log_group.this]
}

########################################
# Resource Policy (allow services to write)
########################################

resource "aws_cloudwatch_log_resource_policy" "this" {
  count = var.resource_policy != null ? 1 : 0

  policy_name     = "${var.name_prefix}-log-policy"
  policy_document = var.resource_policy
}
