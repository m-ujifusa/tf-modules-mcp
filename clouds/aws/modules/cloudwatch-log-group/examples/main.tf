########################################
# CloudWatch Log Group -- Example Configurations
########################################
#
# | Configuration                       | Cost/mo (10GB/mo) | Use case                  |
# |-------------------------------------|-------------------|---------------------------|
# | Lambda + ECS groups, 30-day         | ~$5               | App logs                  |
# | VPC Flow Logs, 7-day                | ~$1               | Network troubleshooting   |
# | Audit logs, 365-day, KMS            | ~$18              | Compliance                |
#

########################################
# Application Log Groups
########################################

module "app_logs" {
  source = "../"

  name_prefix       = "myapp-prod"
  retention_in_days = 30

  log_group_names = [
    "/ecs/myapp-api",
    "/ecs/myapp-worker",
    "/aws/lambda/myapp-processor",
    "/aws/lambda/myapp-scheduler",
  ]

  # Extract error count metric from API logs
  metric_filters = [
    {
      name             = "api-error-count"
      log_group_name   = "/ecs/myapp-api"
      pattern          = "[timestamp, requestId, level=\"ERROR\", ...]"
      metric_name      = "ErrorCount"
      metric_namespace = "MyApp/API"
    },
    {
      name             = "api-latency"
      log_group_name   = "/ecs/myapp-api"
      pattern          = "[timestamp, requestId, level, duration, ...]"
      metric_name      = "RequestDuration"
      metric_namespace = "MyApp/API"
      metric_value     = "$duration"
      unit             = "Milliseconds"
    }
  ]

  tags = { Environment = "production" }
}

########################################
# VPC Flow Logs
########################################

module "vpc_flow_logs" {
  source = "../"

  name_prefix       = "myapp-network"
  retention_in_days = 7

  log_group_names = ["/vpc/flow-logs/myapp-prod"]

  # Allow VPC Flow Logs service to write
  resource_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Service = "delivery.logs.amazonaws.com" }
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
      Resource = "arn:aws:logs:*:*:log-group:/vpc/flow-logs/*:*"
    }]
  })

  tags = { Environment = "production" }
}

########################################
# Audit Logs -- Long retention, encrypted
########################################

module "audit_logs" {
  source = "../"

  name_prefix       = "myapp-audit"
  retention_in_days = 365
  kms_key_arn       = module.kms.key_arn
  skip_destroy      = true  # Preserve audit trail even if TF resource is removed

  log_group_names = [
    "/audit/cloudtrail",
    "/audit/api-access",
    "/audit/auth",
  ]

  tags = {
    Environment = "production"
    Compliance  = "required"
  }
}
