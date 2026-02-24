########################################
# EventBridge Rule -- Example Configurations
########################################
#
# | Configuration                       | Cost/mo | Use case                     |
# |-------------------------------------|---------|------------------------------|
# | Scheduled rule (cron)               | $0      | Periodic jobs                |
# | Pattern rule → Lambda               | ~$1/1M  | Reactive to AWS events       |
# | Custom bus → SQS fan-out            | ~$1/1M  | App event routing            |
#

########################################
# Scheduled Job -- Daily report
########################################

module "scheduler" {
  source = "../"

  name_prefix = "myapp-prod"

  rules = [
    {
      name                = "daily-report"
      description         = "Trigger daily report Lambda at 8am UTC"
      schedule_expression = "cron(0 8 * * ? *)"
    },
    {
      name                = "hourly-cleanup"
      schedule_expression = "rate(1 hour)"
    }
  ]

  targets = [
    {
      rule      = "daily-report"
      target_id = "report-lambda"
      arn       = module.lambda_report.function_arn
      input     = jsonencode({ type = "daily" })
    },
    {
      rule      = "hourly-cleanup"
      target_id = "cleanup-lambda"
      arn       = module.lambda_cleanup.function_arn
    }
  ]

  tags = { Environment = "production" }
}

# Lambda permission for EventBridge
resource "aws_lambda_permission" "scheduler" {
  for_each = {
    daily  = module.lambda_report.function_name
    hourly = module.lambda_cleanup.function_name
  }

  statement_id  = "AllowEventBridge-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = each.value
  principal     = "events.amazonaws.com"
  source_arn    = module.scheduler.rule_arns["${each.key == "daily" ? "daily-report" : "hourly-cleanup"}"]
}

########################################
# Pattern Rule -- React to S3 events
########################################

module "s3_events" {
  source = "../"

  name_prefix = "myapp-s3"

  rules = [
    {
      name        = "s3-object-created"
      description = "Route S3 PutObject events to processing queue"
      event_pattern = jsonencode({
        source      = ["aws.s3"]
        detail-type = ["Object Created"]
        detail = {
          bucket = { name = ["myapp-prod-data"] }
        }
      })
    }
  ]

  targets = [
    {
      rule      = "s3-object-created"
      target_id = "processing-queue"
      arn       = module.jobs_queue.queue_arn
      dlq_arn   = module.jobs_queue.dlq_arn
    }
  ]

  tags = { Environment = "production" }
}

########################################
# Custom Event Bus -- Application events
########################################

module "app_events" {
  source = "../"

  name_prefix      = "myapp"
  create_event_bus = true

  rules = [
    {
      name        = "order-events"
      event_pattern = jsonencode({
        source      = ["myapp.orders"]
        detail-type = ["OrderCreated", "OrderCancelled"]
      })
    }
  ]

  targets = [
    {
      rule      = "order-events"
      target_id = "orders-queue"
      arn       = module.orders_queue.queue_arn
    }
  ]

  tags = { Environment = "production" }
}
