########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# Lambda pricing has two dimensions: requests + duration.
#
# Requests: $0.20 per 1M requests (first 1M/mo free)
# Duration: $0.0000166667 per GB-second (first 400K GB-sec/mo free)
#
# Example monthly costs (arm64 pricing, ~20% cheaper than x86):
#
# | Invocations/mo | Memory | Avg Duration | Requests | Duration | Total   |
# |----------------|--------|-------------|----------|----------|---------|
# | 100K           | 128 MB | 100ms       | $0       | $0       | ~$0*    |
# | 1M             | 128 MB | 200ms       | $0.20    | $1.87    | ~$2     |
# | 1M             | 512 MB | 200ms       | $0.20    | $7.47    | ~$8     |
# | 10M            | 256 MB | 100ms       | $2.00    | $18.67   | ~$21    |
# | 10M            | 1024 MB| 500ms       | $2.00    | $74.67   | ~$77    |
# | 100M           | 128 MB | 50ms        | $20.00   | $9.33    | ~$29    |
#
# *Free tier covers first 1M requests + 400K GB-seconds per month.
#
# Provisioned concurrency (eliminates cold starts):
#   ~$0.015/hr per provisioned unit = ~$11/mo per unit
#   Example: 5 provisioned = ~$55/mo (on top of invocation costs)
#
# VPC-attached functions: no additional Lambda cost, but ENI creation
# adds 1-2s to cold starts (mitigated by provisioned concurrency).
#
# CloudWatch Logs: ~$0.50/GB ingested + $0.03/GB stored.
#

locals {
  full_name    = "${var.name_prefix}-${var.function_name}"
  package_type = var.image_uri != null ? "Image" : "Zip"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "lambda-function"
  })
}

########################################
# IAM Role -- Lambda Execution
########################################

resource "aws_iam_role" "lambda" {
  name = "${local.full_name}-lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

# Basic execution: CloudWatch Logs permissions
resource "aws_iam_role_policy_attachment" "basic_execution" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# VPC access: ENI management permissions (only when VPC-attached)
resource "aws_iam_role_policy_attachment" "vpc_access" {
  count = var.vpc_config != null ? 1 : 0

  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

# Additional managed policies
resource "aws_iam_role_policy_attachment" "additional" {
  count = length(var.policy_arns)

  role       = aws_iam_role.lambda.name
  policy_arn = var.policy_arns[count.index]
}

# Inline policy
resource "aws_iam_role_policy" "inline" {
  count = var.inline_policy != null ? 1 : 0

  name   = "${local.full_name}-inline"
  role   = aws_iam_role.lambda.id
  policy = var.inline_policy
}

########################################
# CloudWatch Log Group
########################################
# Created before the function so the log group is managed by Terraform
# (not auto-created by Lambda, which uses infinite retention by default).

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${local.full_name}"
  retention_in_days = var.log_retention_days

  tags = local.common_tags
}

########################################
# Lambda Function
########################################

resource "aws_lambda_function" "this" {
  function_name = local.full_name
  description   = var.description
  role          = aws_iam_role.lambda.arn

  # Deployment package -- exactly one of these will be set
  package_type      = local.package_type
  filename          = var.filename
  source_code_hash  = var.source_code_hash
  s3_bucket         = var.s3_bucket
  s3_key            = var.s3_key
  s3_object_version = var.s3_object_version
  image_uri         = var.image_uri

  # Runtime config -- not used for container images
  runtime       = local.package_type == "Zip" ? var.runtime : null
  handler       = local.package_type == "Zip" ? var.handler : null
  architectures = var.architectures
  layers        = local.package_type == "Zip" ? var.layer_arns : null

  # Resources
  memory_size = var.memory_size_mb
  timeout     = var.timeout_seconds

  ephemeral_storage {
    size = var.ephemeral_storage_mb
  }

  # Environment variables
  dynamic "environment" {
    for_each = length(var.environment_variables) > 0 ? [1] : []

    content {
      variables = var.environment_variables
    }
  }

  # VPC configuration
  dynamic "vpc_config" {
    for_each = var.vpc_config != null ? [var.vpc_config] : []

    content {
      subnet_ids         = vpc_config.value.subnet_ids
      security_group_ids = vpc_config.value.security_group_ids
    }
  }

  # Concurrency
  reserved_concurrent_executions = var.reserved_concurrent_executions

  tags = merge(local.common_tags, {
    Name = local.full_name
  })

  depends_on = [
    aws_iam_role_policy_attachment.basic_execution,
    aws_cloudwatch_log_group.lambda,
  ]
}

########################################
# Provisioned Concurrency
########################################
# Uses $LATEST qualifier. For production, consider publishing a version
# and pointing provisioned concurrency at it for immutable deployments.

resource "aws_lambda_provisioned_concurrency_config" "this" {
  count = var.provisioned_concurrency > 0 ? 1 : 0

  function_name                     = aws_lambda_function.this.function_name
  qualifier                         = aws_lambda_function.this.version
  provisioned_concurrent_executions = var.provisioned_concurrency
}

########################################
# Invoke Permissions (Triggers)
########################################
# Grants other AWS services permission to invoke this function.
# Without this, services like API Gateway, S3, or EventBridge
# will get "Access Denied" when trying to call the function.

resource "aws_lambda_permission" "triggers" {
  for_each = var.allowed_triggers

  statement_id  = each.key
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.this.function_name
  principal     = each.value.principal
  source_arn    = each.value.source_arn
}
