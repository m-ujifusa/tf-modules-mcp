########################################
# CloudTrail Module
########################################
#
# Approximate monthly costs:
#   Management events (first trail): Free (one free trail per region)
#   Management events (additional):  $2.00 per 100K events
#   Data events (S3, Lambda):        $0.10 per 100K events
#   Insights events:                 $0.35 per 100K write management events analyzed
#   S3 storage:                      $0.023/GB/month
#   CloudWatch Logs delivery:        $0.50/GB ingested
#
#   Typical cost (one trail, management only):  ~$0-5/month
#   Data events at scale (1B events/month):     ~$1,000/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cloudtrail"
  })

  trail_name = "${var.name_prefix}-trail"
}

########################################
# IAM Role for CloudWatch Logs delivery
########################################

resource "aws_iam_role" "cloudwatch" {
  count = var.log_group_arn != null ? 1 : 0

  name = "${var.name_prefix}-cloudtrail-cw-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-cloudtrail-cw-role"
  })
}

resource "aws_iam_role_policy" "cloudwatch" {
  count = var.log_group_arn != null ? 1 : 0

  name = "${var.name_prefix}-cloudtrail-cw-policy"
  role = aws_iam_role.cloudwatch[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailCreateLogStream"
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream"
        ]
        Resource = "${var.log_group_arn}:log-stream:*"
      },
      {
        Sid    = "AWSCloudTrailPutLogEvents"
        Effect = "Allow"
        Action = [
          "logs:PutLogEvents"
        ]
        Resource = "${var.log_group_arn}:log-stream:*"
      }
    ]
  })
}

########################################
# CloudTrail
########################################

resource "aws_cloudtrail" "this" {
  name                          = local.trail_name
  s3_bucket_name                = var.s3_bucket_name
  s3_key_prefix                 = var.s3_key_prefix != null ? var.s3_key_prefix : var.name_prefix
  include_global_service_events = true
  is_multi_region_trail         = var.multi_region
  enable_log_file_validation    = true
  kms_key_id                    = var.kms_key_arn

  cloud_watch_logs_group_arn = var.log_group_arn != null ? "${var.log_group_arn}:*" : null
  cloud_watch_logs_role_arn  = var.log_group_arn != null ? aws_iam_role.cloudwatch[0].arn : null

  dynamic "event_selector" {
    for_each = var.event_selectors
    content {
      read_write_type           = lookup(event_selector.value, "read_write_type", "All")
      include_management_events = lookup(event_selector.value, "include_management_events", true)

      dynamic "data_resource" {
        for_each = lookup(event_selector.value, "data_resources", [])
        content {
          type   = data_resource.value.type
          values = data_resource.value.values
        }
      }
    }
  }

  dynamic "insight_selector" {
    for_each = var.enable_insight ? [1] : []
    content {
      insight_type = "ApiCallRateInsight"
    }
  }

  tags = merge(local.common_tags, {
    Name = local.trail_name
  })
}
