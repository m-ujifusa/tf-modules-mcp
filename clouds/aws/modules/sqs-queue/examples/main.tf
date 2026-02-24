########################################
# SQS Queue -- Example Configurations
########################################
#
# | Configuration                     | Cost/mo (10M msg) | Use case                 |
# |-----------------------------------|-------------------|--------------------------|
# | Standard, with DLQ                | ~$4               | Async task processing    |
# | FIFO, deduplication               | ~$5               | Ordered, exactly-once    |
# | SNS → SQS fan-out                 | ~$4               | Pub/sub pattern          |
#

########################################
# Standard Queue -- Lambda consumer
########################################

module "jobs_queue" {
  source = "../"

  name_prefix = "myapp-prod"

  visibility_timeout_seconds = 300  # Match Lambda timeout
  receive_wait_time_seconds  = 20   # Long polling

  create_dlq        = true
  max_receive_count = 3

  tags = { Environment = "production" }
}

# Allow SNS to send to this queue
resource "aws_sqs_queue_policy" "sns_send" {
  queue_url = module.jobs_queue.queue_url
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = module.jobs_queue.queue_arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = module.notifications.topic_arn }
      }
    }]
  })
}

# Lambda reads from queue
resource "aws_lambda_event_source_mapping" "jobs" {
  event_source_arn = module.jobs_queue.queue_arn
  function_name    = module.lambda.function_name
  batch_size       = 10
}

########################################
# FIFO Queue -- Ordered processing
########################################

module "orders_queue" {
  source = "../"

  name_prefix                 = "myapp-orders"
  fifo_queue                  = true
  content_based_deduplication = true

  visibility_timeout_seconds = 60
  create_dlq                 = true
  max_receive_count           = 5

  tags = { Environment = "production" }
}
