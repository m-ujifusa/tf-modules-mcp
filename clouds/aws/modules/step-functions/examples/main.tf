########################################
# Step Functions -- Example Configurations
########################################
#
# | Configuration                               | Cost/mo       | Use case                            |
# |---------------------------------------------|---------------|-------------------------------------|
# | STANDARD, 100K transitions, logging on      | ~$2.50        | Order processing, long workflows    |
# | EXPRESS, 10M executions (1s avg), tracing   | ~$10.60       | High-volume event processing        |
# | STANDARD, 1M transitions, custom policy     | ~$25.00       | Complex ML/data pipelines           |
#

########################################
# Simple Order Processing Workflow (STANDARD)
########################################

module "order_workflow" {
  source = "../"

  name_prefix        = "myapp-prod"
  state_machine_name = "order-processing"
  type               = "STANDARD"
  enable_tracing     = true
  create_log_group   = true
  log_retention_days = 30

  definition = jsonencode({
    Comment = "Order processing workflow"
    StartAt = "ValidateOrder"
    States = {
      ValidateOrder = {
        Type     = "Task"
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:validate-order"
        Next     = "ProcessPayment"
      }
      ProcessPayment = {
        Type     = "Task"
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:process-payment"
        Next     = "SendConfirmation"
      }
      SendConfirmation = {
        Type     = "Task"
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:send-confirmation"
        End      = true
      }
    }
  })

  execution_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["lambda:InvokeFunction"]
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:*"
      },
      {
        Effect   = "Allow"
        Action   = ["logs:*"]
        Resource = "*"
      }
    ]
  })

  tags = {
    Environment = "production"
    Service     = "order-processing"
  }
}

########################################
# High-Volume Event Processor (EXPRESS)
########################################

module "event_processor" {
  source = "../"

  name_prefix        = "myapp-prod"
  state_machine_name = "event-processor"
  type               = "EXPRESS"
  enable_tracing     = true
  create_log_group   = true
  log_retention_days = 7

  definition = jsonencode({
    Comment = "High-volume event processing"
    StartAt = "ProcessEvent"
    States = {
      ProcessEvent = {
        Type     = "Task"
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:process-event"
        End      = true
      }
    }
  })

  tags = {
    Environment = "production"
    Service     = "event-processing"
  }
}

########################################
# Data Pipeline (STANDARD, Full Permissions)
########################################

module "data_pipeline" {
  source = "../"

  name_prefix        = "myapp-prod"
  state_machine_name = "data-pipeline"
  type               = "STANDARD"
  enable_tracing     = true
  create_log_group   = true
  log_retention_days = 90

  definition = jsonencode({
    Comment = "Data ingestion and transformation pipeline"
    StartAt = "IngestData"
    States = {
      IngestData = {
        Type     = "Task"
        Resource = "arn:aws:states:::dynamodb:putItem"
        Parameters = {
          TableName = "myapp-prod-events"
          Item = {
            id = { "S.$" = "$.id" }
          }
        }
        Next = "TransformData"
      }
      TransformData = {
        Type     = "Task"
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:transform-data"
        End      = true
      }
    }
  })

  execution_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["lambda:InvokeFunction"]
        Resource = "arn:aws:lambda:us-east-1:111122223333:function:*"
      },
      {
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem", "dynamodb:GetItem", "dynamodb:UpdateItem"]
        Resource = "arn:aws:dynamodb:us-east-1:111122223333:table/myapp-*"
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = "arn:aws:sqs:us-east-1:111122223333:myapp-*"
      },
      {
        Effect   = "Allow"
        Action   = ["logs:*", "xray:*"]
        Resource = "*"
      }
    ]
  })

  tags = {
    Environment = "production"
    Service     = "data-pipeline"
  }
}
