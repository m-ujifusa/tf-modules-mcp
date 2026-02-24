# Lambda Function

This module creates an AWS Lambda function with an execution role, CloudWatch log group, and optional resource-based permissions for triggers. It supports deployment from local zip files, S3 objects, or container images from ECR.

Features include VPC integration, provisioned concurrency, environment variables, Lambda layers, concurrency controls, and flexible IAM policy management. Optimized for arm64 (Graviton2) by default for ~20% cost savings. Ideal for API handlers, event processors, scheduled jobs, and serverless data pipelines.

<!-- BEGIN_TF_DOCS -->

## Cost Summary

Lambda pricing has two dimensions: requests + duration.

- Requests: $0.20 per 1M requests (first 1M/mo free)
- Duration: $0.0000166667 per GB-second (first 400K GB-sec/mo free)

Example monthly costs (arm64 pricing, ~20% cheaper than x86):

| Invocations/mo | Memory  | Avg Duration | Requests | Duration | Total   |
|----------------|---------|--------------|----------|----------|---------|
| 100K           | 128 MB  | 100ms        | $0       | $0       | ~$0*    |
| 1M             | 128 MB  | 200ms        | $0.20    | $1.87    | ~$2     |
| 1M             | 512 MB  | 200ms        | $0.20    | $7.47    | ~$8     |
| 10M            | 256 MB  | 100ms        | $2.00    | $18.67   | ~$21    |
| 10M            | 1024 MB | 500ms        | $2.00    | $74.67   | ~$77    |
| 100M           | 128 MB  | 50ms         | $20.00   | $9.33    | ~$29    |

*Free tier covers first 1M requests + 400K GB-seconds per month.

Provisioned concurrency (eliminates cold starts): ~$0.015/hr per provisioned unit = ~$11/mo per unit. VPC-attached functions have no additional Lambda cost, but ENI creation adds 1-2s to cold starts.

## Usage

```hcl
# API Handler -- ~$3/mo at 1M requests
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
```

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.5.0 |
| aws | ~> 5.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| name_prefix | Prefix applied to all resource names (e.g., 'myapp-prod') | `string` | n/a | yes |
| function_name | Name of the Lambda function. Combined with name_prefix as '{name_prefix}-{function_name}'. | `string` | n/a | yes |
| description | Description of what the function does. | `string` | `""` | no |
| runtime | Lambda runtime identifier (e.g., 'python3.12', 'nodejs20.x', 'provided.al2023'). | `string` | n/a | yes |
| handler | Function entrypoint in the format 'file.function' (e.g., 'main.handler', 'index.handler'). Not used with container images. | `string` | `"index.handler"` | no |
| architectures | CPU architecture: ['x86_64'] or ['arm64']. arm64 (Graviton2) is ~20% cheaper and often faster for compute-bound functions. | `list(string)` | `["arm64"]` | no |
| filename | Path to the local .zip deployment package. Mutually exclusive with s3_bucket and image_uri. | `string` | `null` | no |
| s3_bucket | S3 bucket containing the deployment package. Used with s3_key. | `string` | `null` | no |
| s3_key | S3 object key for the deployment package. | `string` | `null` | no |
| s3_object_version | S3 object version of the deployment package. Use for rollback capability. | `string` | `null` | no |
| image_uri | ECR image URI for container-based Lambda (e.g., '123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:latest'). | `string` | `null` | no |
| source_code_hash | Base64-encoded SHA256 hash of the deployment package. Triggers redeployment on code changes. Use `filebase64sha256("lambda.zip")` for local files. | `string` | `null` | no |
| memory_size_mb | Memory allocation in MB. Also scales CPU proportionally. 1769 MB = 1 vCPU. | `number` | `128` | no |
| timeout_seconds | Maximum execution time in seconds. API-triggered functions should be short (30s). Batch processing can go up to 900s (15 min). | `number` | `30` | no |
| ephemeral_storage_mb | Size of the /tmp directory in MB. Default 512. Increase for functions that need temp disk (file processing, ML models). | `number` | `512` | no |
| environment_variables | Map of environment variables for the function. Encrypted at rest with the function's KMS key. | `map(string)` | `{}` | no |
| vpc_config | VPC configuration for the function. Required to access resources in a VPC (RDS, ElastiCache, etc.). Adds cold start latency (~1-2s). Leave null for functions that only access public AWS APIs. | `object({ subnet_ids = list(string), security_group_ids = list(string) })` | `null` | no |
| layer_arns | List of Lambda Layer ARNs to attach. Max 5 layers. Use for shared dependencies, extensions, or custom runtimes. | `list(string)` | `[]` | no |
| reserved_concurrent_executions | Maximum concurrent executions reserved for this function. -1 = unreserved (uses account pool). Set to 0 to disable the function. Use to protect downstream services from overload. | `number` | `-1` | no |
| provisioned_concurrency | Number of pre-initialized execution environments. Eliminates cold starts but costs ~$0.015/hr per unit. Set 0 to disable. | `number` | `0` | no |
| policy_arns | List of IAM policy ARNs to attach to the function's execution role. | `list(string)` | `[]` | no |
| inline_policy | Optional inline IAM policy JSON document for the function's execution role. | `string` | `null` | no |
| log_retention_days | Number of days to retain function logs in CloudWatch. | `number` | `30` | no |
| allowed_triggers | Map of services allowed to invoke this function. Key is a friendly name, value configures the Lambda permission. | `map(object({ principal = string, source_arn = optional(string) }))` | `{}` | no |
| tags | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| function_name | Name of the Lambda function |
| function_arn | ARN of the Lambda function |
| invoke_arn | ARN used to invoke the function (for API Gateway integration) |
| qualified_arn | ARN with version qualifier |
| version | Latest published version of the function |
| role_arn | ARN of the Lambda execution role. Use for attaching additional policies. |
| role_name | Name of the Lambda execution role. |
| log_group_name | Name of the CloudWatch Log Group |
| log_group_arn | ARN of the CloudWatch Log Group |

<!-- END_TF_DOCS -->
