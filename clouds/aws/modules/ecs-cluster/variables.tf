########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod'). Used as the ECS cluster name."
  type        = string
}

########################################
# Capacity Providers
########################################

variable "enable_fargate" {
  description = "Enable the FARGATE capacity provider. Disable only if running a purely EC2-backed cluster."
  type        = bool
  default     = true
}

variable "enable_fargate_spot" {
  description = "Enable the FARGATE_SPOT capacity provider for cost savings on fault-tolerant workloads. Spot tasks can be interrupted with 2 minutes notice."
  type        = bool
  default     = true
}

variable "default_capacity_provider_strategy" {
  description = "Default capacity provider strategy for services that don't specify their own. Weight determines the relative proportion of tasks placed on each provider. Base sets the minimum number of tasks on the specified provider."
  type = list(object({
    capacity_provider = string
    weight            = optional(number, 1)
    base              = optional(number, 0)
  }))
  default = [{
    capacity_provider = "FARGATE"
    weight            = 1
    base              = 1
  }]
}

variable "ec2_capacity_providers" {
  description = "Map of EC2 Auto Scaling-based capacity providers to create. Key is a short name (e.g., 'gpu', 'spot'). Each entry requires an existing ASG ARN. Managed scaling automatically adjusts ASG size based on pending ECS tasks."
  type = map(object({
    auto_scaling_group_arn         = string
    managed_termination_protection = optional(bool, true)
    managed_scaling_enabled        = optional(bool, true)
    target_capacity_percent        = optional(number, 100)
    minimum_scaling_step_size      = optional(number, 1)
    maximum_scaling_step_size      = optional(number, 10)
  }))
  default = {}
}

########################################
# Observability
########################################

variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights for the cluster. Publishes per-service and per-task metrics (CPU, memory, network, storage). Adds ~$0.30/metric/mo."
  type        = bool
  default     = true
}

########################################
# Execute Command (ECS Exec)
########################################

variable "enable_execute_command_logging" {
  description = "Enable audit logging for ECS Exec sessions to CloudWatch (and optionally S3). ECS Exec itself is always available -- this controls logging of exec sessions."
  type        = bool
  default     = false
}

variable "execute_command_s3_bucket_name" {
  description = "S3 bucket name for ECS Exec audit logs. Optional -- only used when enable_execute_command_logging is true."
  type        = string
  default     = null
}

variable "execute_command_s3_key_prefix" {
  description = "S3 key prefix for ECS Exec audit logs. Only used when execute_command_s3_bucket_name is set."
  type        = string
  default     = "ecs-exec-logs"
}

variable "log_retention_days" {
  description = "Number of days to retain ECS Exec audit logs in CloudWatch. Common values: 7 (dev), 30 (staging), 90 (production)."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "Must be a valid CloudWatch Logs retention value."
  }
}

########################################
# Service Connect
########################################

variable "enable_service_connect" {
  description = "Create a Cloud Map HTTP namespace for ECS Service Connect. Enables service-to-service communication without a separate service mesh or load balancer."
  type        = bool
  default     = false
}

variable "service_connect_namespace" {
  description = "Name for the Service Connect namespace. Defaults to var.name_prefix if null. Services use this as a DNS suffix (e.g., 'api.myapp-prod')."
  type        = string
  default     = null
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module default tags."
  type        = map(string)
  default     = {}
}
