########################################
# EventBridge Rule Module
########################################
#
# Approximate monthly costs (us-east-1):
#   Custom events:    $1.00/million
#   Cross-account:    $1.00/million
#   Scheduled rules:  free (CloudWatch Events)
#   Schema registry:  $0.10/million events discovered
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "eventbridge-rule"
  })

  bus_name = coalesce(var.event_bus_name, "default")
}

########################################
# Event Bus (optional custom bus)
########################################

resource "aws_cloudwatch_event_bus" "this" {
  count = var.create_event_bus ? 1 : 0

  name = "${var.name_prefix}-bus"
  tags = local.common_tags
}

########################################
# EventBridge Rules
########################################

resource "aws_cloudwatch_event_rule" "this" {
  for_each = { for r in var.rules : r.name => r }

  name           = "${var.name_prefix}-${each.key}"
  description    = lookup(each.value, "description", "Managed by Terraform")
  event_bus_name = var.create_event_bus ? aws_cloudwatch_event_bus.this[0].name : local.bus_name

  # Pattern-based rule
  event_pattern = lookup(each.value, "event_pattern", null)

  # Schedule-based rule
  schedule_expression = lookup(each.value, "schedule_expression", null)

  state = lookup(each.value, "enabled", true) ? "ENABLED" : "DISABLED"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.key}"
  })
}

########################################
# Targets
########################################

resource "aws_cloudwatch_event_target" "this" {
  for_each = { for t in var.targets : "${t.rule}-${t.target_id}" => t }

  rule           = aws_cloudwatch_event_rule.this[each.value.rule].name
  event_bus_name = var.create_event_bus ? aws_cloudwatch_event_bus.this[0].name : local.bus_name
  target_id      = each.value.target_id
  arn            = each.value.arn
  role_arn       = lookup(each.value, "role_arn", null)
  input          = lookup(each.value, "input", null)
  input_path     = lookup(each.value, "input_path", null)

  dynamic "sqs_target" {
    for_each = lookup(each.value, "message_group_id", null) != null ? [1] : []
    content {
      message_group_id = each.value.message_group_id
    }
  }

  dynamic "retry_policy" {
    for_each = lookup(each.value, "max_retry_attempts", null) != null ? [1] : []
    content {
      maximum_event_age_in_seconds = lookup(each.value, "maximum_event_age_in_seconds", 3600)
      maximum_retry_attempts       = each.value.max_retry_attempts
    }
  }

  dynamic "dead_letter_config" {
    for_each = lookup(each.value, "dlq_arn", null) != null ? [1] : []
    content {
      arn = each.value.dlq_arn
    }
  }
}

########################################
# IAM Role for EventBridge → Target
########################################

data "aws_iam_policy_document" "eventbridge_assume" {
  count = var.create_invocation_role ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eventbridge" {
  count = var.create_invocation_role ? 1 : 0

  name               = "${var.name_prefix}-eventbridge-role"
  assume_role_policy = data.aws_iam_policy_document.eventbridge_assume[0].json
  tags               = local.common_tags
}

resource "aws_iam_role_policy" "eventbridge" {
  count = var.create_invocation_role ? 1 : 0

  name   = "eventbridge-invocation"
  role   = aws_iam_role.eventbridge[0].id
  policy = var.invocation_policy
}
