########################################
# SQS Queue Module
########################################
#
# Approximate monthly costs (us-east-1):
#   Standard queue: First 1M requests free, then $0.40/million
#   FIFO queue:     First 1M requests free, then $0.50/million
#   Data transfer:  $0.09/GB (out)
#   Typical at 10M messages/mo: ~$4
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "sqs-queue"
  })

  queue_name     = var.fifo_queue ? "${var.name_prefix}-queue.fifo" : "${var.name_prefix}-queue"
  dlq_name       = var.fifo_queue ? "${var.name_prefix}-dlq.fifo" : "${var.name_prefix}-dlq"
}

########################################
# Dead Letter Queue
########################################

resource "aws_sqs_queue" "dlq" {
  count = var.create_dlq ? 1 : 0

  name                        = local.dlq_name
  fifo_queue                  = var.fifo_queue
  content_based_deduplication = var.fifo_queue ? var.content_based_deduplication : null

  kms_master_key_id                 = var.kms_key_id
  kms_data_key_reuse_period_seconds = var.kms_key_id != null ? 300 : null

  message_retention_seconds = 1209600  # 14 days

  tags = merge(local.common_tags, {
    Name = local.dlq_name
    Role = "dlq"
  })
}

########################################
# Main Queue
########################################

resource "aws_sqs_queue" "this" {
  name                        = local.queue_name
  fifo_queue                  = var.fifo_queue
  content_based_deduplication = var.fifo_queue ? var.content_based_deduplication : null

  # Message settings
  visibility_timeout_seconds = var.visibility_timeout_seconds
  message_retention_seconds  = var.message_retention_seconds
  max_message_size           = var.max_message_size
  delay_seconds              = var.delay_seconds
  receive_wait_time_seconds  = var.receive_wait_time_seconds  # Long polling

  # Encryption
  kms_master_key_id                 = var.kms_key_id
  kms_data_key_reuse_period_seconds = var.kms_key_id != null ? 300 : null

  # DLQ redrive
  redrive_policy = var.create_dlq ? jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq[0].arn
    maxReceiveCount     = var.max_receive_count
  }) : null

  tags = merge(local.common_tags, {
    Name = local.queue_name
  })
}

########################################
# Queue Policy
########################################

resource "aws_sqs_queue_policy" "this" {
  count = var.queue_policy != null ? 1 : 0

  queue_url = aws_sqs_queue.this.id
  policy    = var.queue_policy
}
