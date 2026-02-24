########################################
# SNS Topic Module
########################################
#
# Approximate monthly costs (us-east-1):
#   API requests:       $0.50/million
#   HTTP delivery:      $0.06/million
#   Email delivery:     $2.00/100K
#   SQS delivery:       $0.01/million (negligible)
#   SMS:                $0.00645/message (US)
#   Typical at 1M pub:  ~$0.50–$2/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "sns-topic"
  })

  topic_name = var.fifo_topic ? "${var.name_prefix}-topic.fifo" : "${var.name_prefix}-topic"
}

########################################
# SNS Topic
########################################

resource "aws_sns_topic" "this" {
  name                        = local.topic_name
  display_name                = coalesce(var.display_name, var.name_prefix)
  fifo_topic                  = var.fifo_topic
  content_based_deduplication = var.fifo_topic ? var.content_based_deduplication : null

  kms_master_key_id = var.kms_key_id

  delivery_policy = var.http_success_feedback_role_arn != null ? jsonencode({
    http = {
      defaultHealthyRetryPolicy = {
        minDelayTarget     = 20
        maxDelayTarget     = 20
        numRetries         = 3
        numMaxDelayRetries = 0
        numNoDelayRetries  = 0
        numMinDelayRetries = 0
        backoffFunction    = "linear"
      }
      disableSubscriptionOverrides = false
    }
  }) : null

  tags = merge(local.common_tags, {
    Name = local.topic_name
  })
}

########################################
# Topic Policy
########################################

resource "aws_sns_topic_policy" "this" {
  count = var.topic_policy != null ? 1 : 0

  arn    = aws_sns_topic.this.arn
  policy = var.topic_policy
}

########################################
# Subscriptions
########################################

resource "aws_sns_topic_subscription" "this" {
  for_each = { for s in var.subscriptions : "${s.protocol}-${s.endpoint}" => s }

  topic_arn             = aws_sns_topic.this.arn
  protocol              = each.value.protocol
  endpoint              = each.value.endpoint
  raw_message_delivery  = lookup(each.value, "raw_message_delivery", false)
  filter_policy         = lookup(each.value, "filter_policy", null)
  filter_policy_scope   = lookup(each.value, "filter_policy", null) != null ? lookup(each.value, "filter_policy_scope", "MessageAttributes") : null
  endpoint_auto_confirms = contains(["http", "https"], each.value.protocol)
}
