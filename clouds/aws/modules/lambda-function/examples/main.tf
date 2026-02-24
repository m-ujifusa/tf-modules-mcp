########################################
# Lambda Function Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, arm64):
#
# | Config              | Invocations/mo | Memory  | Avg Duration | Cost/mo   |
# |---------------------|----------------|---------|-------------|-----------|
# | API handler         | 1M             | 256 MB  | 100ms       | ~$3       |
# | Event processor     | 5M             | 512 MB  | 200ms       | ~$40      |
# | Cron job            | 720 (hourly)   | 128 MB  | 5s          | ~$0*      |
# | Heavy processing    | 1M             | 1024 MB | 500ms       | ~$77      |
# | With provisioned(5) | 1M             | 256 MB  | 100ms       | ~$58      |
#
# *Free tier covers low-volume functions. Provisioned concurrency adds ~$11/unit/mo.
#

########################################
# API Handler -- ~$3/mo at 1M requests
########################################
# Lightweight function behind API Gateway. Low memory, short timeout.
# arm64 (Graviton2) for ~20% cost savings over x86.

module "lambda_api_handler" {
  source = "../"

  name_prefix   = "myapp-prod"
  function_name = "api-handler"
  description   = "Handles REST API requests from API Gateway"

  runtime       = "python3.12"
  handler       = "main.handler"
  architectures = ["arm64"]

  filename         = "dist/api-handler.zip"
  source_code_hash = filebase64sha256("dist/api-handler.zip")

  memory_size_mb  = 256
  timeout_seconds = 10

  environment_variables = {
    STAGE      = "production"
    TABLE_NAME = "myapp-sessions"
  }

  log_retention_days = 30

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "dynamodb:GetItem",
        "dynamodb:PutItem",
        "dynamodb:Query",
      ]
      Resource = ["arn:aws:dynamodb:us-east-1:123456789012:table/myapp-sessions"]
    }]
  })

  allowed_triggers = {
    api_gateway = {
      principal  = "apigateway.amazonaws.com"
      source_arn = "arn:aws:execute-api:us-east-1:123456789012:abc123def/*"
    }
  }

  tags = {
    Environment = "production"
  }
}

########################################
# SQS Event Processor -- ~$40/mo at 5M messages
########################################
# Processes messages from an SQS queue. Higher memory for
# heavier processing. Uses S3 deployment for CI/CD pipelines.

module "lambda_sqs_processor" {
  source = "../"

  name_prefix   = "myapp-prod"
  function_name = "order-processor"
  description   = "Processes order events from the orders SQS queue"

  runtime       = "nodejs20.x"
  handler       = "index.handler"
  architectures = ["arm64"]

  s3_bucket = "myapp-deployments"
  s3_key    = "lambda/order-processor/v1.0.0.zip"

  memory_size_mb  = 512
  timeout_seconds = 60

  reserved_concurrent_executions = 10 # Protect downstream DB from overload

  environment_variables = {
    QUEUE_URL = "https://sqs.us-east-1.amazonaws.com/123456789012/orders"
    DB_HOST   = "myapp-db.cluster-abc123.us-east-1.rds.amazonaws.com"
  }

  log_retention_days = 90

  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSQSFullAccess",
  ]

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = ["arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db-*"]
    }]
  })

  allowed_triggers = {
    sqs = {
      principal  = "sqs.amazonaws.com"
      source_arn = "arn:aws:sqs:us-east-1:123456789012:orders"
    }
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Scheduled Cron Job -- ~$0/mo (free tier)
########################################
# Runs every hour. Minimal resources. Good for health checks,
# cleanup tasks, report generation.

module "lambda_cron" {
  source = "../"

  name_prefix   = "myapp-prod"
  function_name = "db-cleanup"
  description   = "Hourly cleanup of expired sessions from DynamoDB"

  runtime       = "python3.12"
  handler       = "cleanup.handler"
  architectures = ["arm64"]

  filename         = "dist/db-cleanup.zip"
  source_code_hash = filebase64sha256("dist/db-cleanup.zip")

  memory_size_mb  = 128
  timeout_seconds = 300

  environment_variables = {
    TABLE_NAME    = "myapp-sessions"
    MAX_AGE_HOURS = "24"
  }

  log_retention_days = 14

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "dynamodb:Scan",
        "dynamodb:DeleteItem",
      ]
      Resource = ["arn:aws:dynamodb:us-east-1:123456789012:table/myapp-sessions"]
    }]
  })

  allowed_triggers = {
    eventbridge = {
      principal  = "events.amazonaws.com"
      source_arn = "arn:aws:events:us-east-1:123456789012:rule/hourly-cleanup"
    }
  }

  tags = {
    Environment = "production"
  }
}

########################################
# VPC-Attached Function -- ~$77/mo at 1M requests
########################################
# Accesses RDS in a private subnet. VPC attachment adds cold
# start latency (~1-2s). Use provisioned concurrency if
# latency-sensitive.

module "lambda_vpc" {
  source = "../"

  name_prefix   = "myapp-prod"
  function_name = "data-sync"
  description   = "Syncs data from RDS to S3 for analytics"

  runtime       = "python3.12"
  handler       = "sync.handler"
  architectures = ["arm64"]

  filename         = "dist/data-sync.zip"
  source_code_hash = filebase64sha256("dist/data-sync.zip")

  memory_size_mb  = 1024
  timeout_seconds = 900

  vpc_config = {
    subnet_ids         = module.vpc.private_subnet_ids
    security_group_ids = [aws_security_group.lambda.id]
  }

  environment_variables = {
    DB_HOST   = "myapp-db.cluster-abc123.us-east-1.rds.amazonaws.com"
    S3_BUCKET = "myapp-analytics"
  }

  log_retention_days = 90

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = ["arn:aws:s3:::myapp-analytics/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = ["arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db-*"]
      },
    ]
  })

  allowed_triggers = {
    eventbridge = {
      principal  = "events.amazonaws.com"
      source_arn = "arn:aws:events:us-east-1:123456789012:rule/daily-sync"
    }
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Container-Based Function -- cost varies
########################################
# Uses a Docker image from ECR. Good for functions with complex
# native dependencies, ML models, or large runtimes.
# Max image size: 10 GB.

module "lambda_container" {
  source = "../"

  name_prefix   = "myapp-prod"
  function_name = "ml-inference"
  description   = "ML model inference endpoint"

  runtime       = "python3.12" # Ignored for container images, but required by variable
  architectures = ["arm64"]

  image_uri = "123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp-ml:v1.2.0"

  memory_size_mb       = 3008
  timeout_seconds      = 60
  ephemeral_storage_mb = 2048

  provisioned_concurrency = 2 # Eliminate cold starts for inference

  log_retention_days = 30

  tags = {
    Environment = "production"
  }
}
