########################################
# SNS Topic -- Example Configurations
########################################
#
# | Configuration                 | Cost/mo | Use case                     |
# |-------------------------------|---------|------------------------------|
# | Topic + SQS fan-out           | ~$0.50  | Decouple producers/consumers |
# | Topic + email alerts          | ~$0.50  | Ops notifications            |
# | Topic + Lambda filter policy  | ~$0.50  | Event routing                |
#

########################################
# Notifications Topic -- Email + SQS fan-out
########################################

module "notifications" {
  source = "../"

  name_prefix  = "myapp-prod"
  display_name = "MyApp"
  kms_key_id   = "alias/aws/sns"

  subscriptions = [
    {
      protocol = "email"
      endpoint = "ops@example.com"
    },
    {
      protocol             = "sqs"
      endpoint             = module.jobs_queue.queue_arn
      raw_message_delivery = true
    }
  ]

  tags = { Environment = "production" }
}

########################################
# Events Topic -- Filter-based routing
########################################

module "events_topic" {
  source = "../"

  name_prefix = "myapp-events"

  subscriptions = [
    {
      protocol = "sqs"
      endpoint = module.orders_queue.queue_arn
      # Only route order events to orders queue
      filter_policy = jsonencode({
        eventType = ["order.created", "order.updated", "order.cancelled"]
      })
    },
    {
      protocol = "sqs"
      endpoint = module.inventory_queue.queue_arn
      filter_policy = jsonencode({
        eventType = ["inventory.updated", "inventory.low"]
      })
    },
    {
      protocol = "lambda"
      endpoint = module.audit_lambda.function_arn
      # Audit lambda receives all events (no filter)
    }
  ]

  tags = { Environment = "production" }
}
