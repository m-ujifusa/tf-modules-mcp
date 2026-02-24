########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "function_name" {
  description = "Name of the Lambda function. Combined with name_prefix as '{name_prefix}-{function_name}'."
  type        = string
}

variable "description" {
  description = "Description of what the function does."
  type        = string
  default     = ""
}

########################################
# Runtime Configuration
########################################
#
# Supported runtimes (as of 2025):
#   Python:     python3.12, python3.11, python3.10, python3.9
#   Node.js:    nodejs22.x, nodejs20.x, nodejs18.x
#   Java:       java21, java17, java11
#   .NET:       dotnet8, dotnet6
#   Go:         provided.al2023 (custom runtime)
#   Rust:       provided.al2023 (custom runtime)
#   Ruby:       ruby3.3, ruby3.2
#
# For Go/Rust, use runtime = "provided.al2023" and compile to a
# bootstrap binary in your deployment package.
#

variable "runtime" {
  description = "Lambda runtime identifier (e.g., 'python3.12', 'nodejs20.x', 'provided.al2023')."
  type        = string
}

variable "handler" {
  description = "Function entrypoint in the format 'file.function' (e.g., 'main.handler', 'index.handler'). Not used with container images."
  type        = string
  default     = "index.handler"
}

variable "architectures" {
  description = "CPU architecture: ['x86_64'] or ['arm64']. arm64 (Graviton2) is ~20% cheaper and often faster for compute-bound functions."
  type        = list(string)
  default     = ["arm64"]

  validation {
    condition     = length(var.architectures) == 1 && contains(["x86_64", "arm64"], var.architectures[0])
    error_message = "Must be ['x86_64'] or ['arm64']."
  }
}

########################################
# Deployment Package
########################################
#
# Three deployment methods:
#
# | Method     | Variable          | Use Case                                          |
# |------------|-------------------|---------------------------------------------------|
# | Zip file   | filename          | Local .zip archive, simple deployments             |
# | S3         | s3_bucket + s3_key| CI/CD pipelines, large packages                    |
# | Container  | image_uri         | Docker images from ECR, complex dependencies       |
#
# Only provide ONE of these. The module detects which to use.
#

variable "filename" {
  description = "Path to the local .zip deployment package. Mutually exclusive with s3_bucket and image_uri."
  type        = string
  default     = null
}

variable "s3_bucket" {
  description = "S3 bucket containing the deployment package. Used with s3_key."
  type        = string
  default     = null
}

variable "s3_key" {
  description = "S3 object key for the deployment package."
  type        = string
  default     = null
}

variable "s3_object_version" {
  description = "S3 object version of the deployment package. Use for rollback capability."
  type        = string
  default     = null
}

variable "image_uri" {
  description = "ECR image URI for container-based Lambda (e.g., '123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:latest')."
  type        = string
  default     = null
}

variable "source_code_hash" {
  description = "Base64-encoded SHA256 hash of the deployment package. Triggers redeployment on code changes. Use `filebase64sha256(\"lambda.zip\")` for local files."
  type        = string
  default     = null
}

########################################
# Memory and Timeout
########################################
#
# Memory also controls CPU allocation:
#   128 MB  = minimal CPU (cold starts are slow)
#   512 MB  = ~0.33 vCPU
#   1024 MB = ~0.58 vCPU
#   1769 MB = 1 full vCPU
#   3538 MB = 2 vCPU
#   10240 MB = 6 vCPU (max)
#
# Higher memory = more CPU = faster execution = potentially cheaper
# due to shorter billed duration. Profile your function to find the
# sweet spot using AWS Lambda Power Tuning.
#

variable "memory_size_mb" {
  description = "Memory allocation in MB. Also scales CPU proportionally. 1769 MB = 1 vCPU."
  type        = number
  default     = 128

  validation {
    condition     = var.memory_size_mb >= 128 && var.memory_size_mb <= 10240
    error_message = "Must be between 128 and 10240 MB."
  }
}

variable "timeout_seconds" {
  description = "Maximum execution time in seconds. API-triggered functions should be short (30s). Batch processing can go up to 900s (15 min)."
  type        = number
  default     = 30

  validation {
    condition     = var.timeout_seconds >= 1 && var.timeout_seconds <= 900
    error_message = "Must be between 1 and 900 seconds."
  }
}

variable "ephemeral_storage_mb" {
  description = "Size of the /tmp directory in MB. Default 512. Increase for functions that need temp disk (file processing, ML models)."
  type        = number
  default     = 512

  validation {
    condition     = var.ephemeral_storage_mb >= 512 && var.ephemeral_storage_mb <= 10240
    error_message = "Must be between 512 and 10240 MB."
  }
}

########################################
# Environment
########################################

variable "environment_variables" {
  description = "Map of environment variables for the function. Encrypted at rest with the function's KMS key."
  type        = map(string)
  default     = {}
  sensitive   = true
}

########################################
# Networking (VPC)
########################################

variable "vpc_config" {
  description = "VPC configuration for the function. Required to access resources in a VPC (RDS, ElastiCache, etc.). Adds cold start latency (~1-2s). Leave null for functions that only access public AWS APIs."
  type = object({
    subnet_ids         = list(string)
    security_group_ids = list(string)
  })
  default = null
}

########################################
# Layers
########################################

variable "layer_arns" {
  description = "List of Lambda Layer ARNs to attach. Max 5 layers. Use for shared dependencies, extensions, or custom runtimes."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.layer_arns) <= 5
    error_message = "Maximum of 5 layers."
  }
}

########################################
# Concurrency
########################################

variable "reserved_concurrent_executions" {
  description = "Maximum concurrent executions reserved for this function. -1 = unreserved (uses account pool). Set to 0 to disable the function. Use to protect downstream services from overload."
  type        = number
  default     = -1

  validation {
    condition     = var.reserved_concurrent_executions >= -1
    error_message = "Must be -1 (unreserved) or >= 0."
  }
}

variable "provisioned_concurrency" {
  description = "Number of pre-initialized execution environments. Eliminates cold starts but costs ~$0.015/hr per unit. Set 0 to disable."
  type        = number
  default     = 0

  validation {
    condition     = var.provisioned_concurrency >= 0
    error_message = "Must be >= 0."
  }
}

########################################
# IAM Policies
########################################

variable "policy_arns" {
  description = "List of IAM policy ARNs to attach to the function's execution role."
  type        = list(string)
  default     = []
}

variable "inline_policy" {
  description = "Optional inline IAM policy JSON document for the function's execution role."
  type        = string
  default     = null
}

########################################
# Logging
########################################

variable "log_retention_days" {
  description = "Number of days to retain function logs in CloudWatch."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "Must be a valid CloudWatch Logs retention value."
  }
}

########################################
# Event Source Triggers
########################################

variable "allowed_triggers" {
  description = "Map of services allowed to invoke this function. Key is a friendly name, value configures the Lambda permission."
  type = map(object({
    principal  = string
    source_arn = optional(string)
  }))
  default = {}
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
