########################################
# Step Functions Module
########################################
#
# Approximate monthly costs:
#   STANDARD workflow:
#     State transitions:           $0.025 per 1,000 transitions
#     1M transitions/month:        ~$25/month
#   EXPRESS workflow:
#     Executions:                  $1.00 per 1M executions
#     Duration:                    $0.00001 per GB-second
#     1M short executions (1s):    ~$1.06/month
#   CloudWatch Logs:               ~$0.50/GB ingested
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "step-functions"
  })

  full_name = "${var.name_prefix}-${var.state_machine_name}"

  # Resolve log group ARN: created internally or provided externally
  resolved_log_group_arn = var.log_group_arn != null ? var.log_group_arn : (
    var.create_log_group ? aws_cloudwatch_log_group.this[0].arn : null
  )

  # Default minimal execution policy if none provided
  default_execution_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogDelivery",
          "logs:GetLogDelivery",
          "logs:UpdateLogDelivery",
          "logs:DeleteLogDelivery",
          "logs:ListLogDeliveries",
          "logs:PutResourcePolicy",
          "logs:DescribeResourcePolicies",
          "logs:DescribeLogGroups"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowXRayTracing"
        Effect = "Allow"
        Action = [
          "xray:PutTraceSegments",
          "xray:PutTelemetryRecords",
          "xray:GetSamplingRules",
          "xray:GetSamplingTargets"
        ]
        Resource = "*"
      }
    ]
  })
}

########################################
# CloudWatch Log Group
########################################

resource "aws_cloudwatch_log_group" "this" {
  count = var.create_log_group ? 1 : 0

  name              = "/aws/states/${local.full_name}"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "/aws/states/${local.full_name}"
  })
}

########################################
# IAM Role for State Machine
########################################

resource "aws_iam_role" "this" {
  name = "${local.full_name}-sfn-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "states.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.full_name}-sfn-role"
  })
}

resource "aws_iam_role_policy" "this" {
  name   = "${local.full_name}-sfn-policy"
  role   = aws_iam_role.this.id
  policy = var.execution_policy != null ? var.execution_policy : local.default_execution_policy
}

########################################
# State Machine
########################################

resource "aws_sfn_state_machine" "this" {
  name       = local.full_name
  definition = var.definition
  type       = var.type
  role_arn   = aws_iam_role.this.arn

  dynamic "logging_configuration" {
    for_each = local.resolved_log_group_arn != null ? [1] : []
    content {
      log_destination        = "${local.resolved_log_group_arn}:*"
      include_execution_data = true
      level                  = "ERROR"
    }
  }

  tracing_configuration {
    enabled = var.enable_tracing
  }

  tags = merge(local.common_tags, {
    Name = local.full_name
  })
}
