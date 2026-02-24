########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-api'). Used as the service name, task family, and container name."
  type        = string
}

variable "cluster_arn" {
  description = "ARN of the ECS cluster to deploy the service into."
  type        = string
}

variable "cluster_name" {
  description = "Name of the ECS cluster. Used for auto-scaling resource ID and CloudWatch log group path."
  type        = string
}

########################################
# Networking
########################################

variable "vpc_id" {
  description = "ID of the VPC for the service's security group."
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the ECS tasks. Use private subnets for production."
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Assign a public IP to tasks. Required for Fargate tasks in public subnets without a NAT gateway. Set false for private subnets."
  type        = bool
  default     = false
}

variable "additional_security_group_ids" {
  description = "Additional security group IDs to attach to the ECS tasks, beyond the one this module creates."
  type        = list(string)
  default     = []
}

variable "ingress_rules" {
  description = "Ingress rules for the service's security group. Typically allows traffic from an ALB security group on the container port."
  type = list(object({
    from_port                = number
    to_port                  = number
    protocol                 = optional(string, "tcp")
    description              = optional(string, "")
    cidr_blocks              = optional(list(string))
    source_security_group_id = optional(string)
  }))
  default = []
}

########################################
# Task Definition -- Compute
########################################

variable "launch_type" {
  description = "Launch type for the service. FARGATE for serverless, EC2 for instance-backed. Ignored when capacity_provider_strategy is set."
  type        = string
  default     = "FARGATE"

  validation {
    condition     = contains(["FARGATE", "EC2"], var.launch_type)
    error_message = "Must be FARGATE or EC2."
  }
}

variable "cpu" {
  description = "Task-level CPU units (Fargate). 256=0.25 vCPU, 512=0.5, 1024=1, 2048=2, 4096=4. Must match valid Fargate cpu/memory combinations."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Task-level memory in MiB (Fargate). Must match a valid Fargate cpu/memory combination. See https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task-cpu-memory-error.html"
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "CPU architecture for the task. ARM64 is ~20% cheaper on Fargate. Ensure your container images support the chosen architecture."
  type        = string
  default     = "ARM64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "Must be X86_64 or ARM64."
  }
}

variable "operating_system_family" {
  description = "OS family for the task. LINUX for most workloads."
  type        = string
  default     = "LINUX"
}

########################################
# Task Definition -- Container
########################################

variable "container_name" {
  description = "Name of the primary container. Defaults to var.name_prefix. Must match the container_name in load_balancer config."
  type        = string
  default     = null
}

variable "container_image" {
  description = "Docker image for the primary container (e.g., '123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:latest' or 'nginx:alpine')."
  type        = string
}

variable "container_cpu" {
  description = "CPU units reserved for the primary container. 0 means no reservation (shares task-level CPU). Set explicitly when running sidecars."
  type        = number
  default     = 0
}

variable "container_memory" {
  description = "Memory (MiB) reserved for the primary container. Null means no hard limit (uses task-level memory). Set explicitly when running sidecars."
  type        = number
  default     = null
}

variable "port_mappings" {
  description = "Port mappings for the primary container. The first entry is used for ALB target group registration."
  type = list(object({
    container_port = number
    protocol       = optional(string, "tcp")
    name           = optional(string)
  }))
  default = [{
    container_port = 8080
    protocol       = "tcp"
    name           = "http"
  }]
}

variable "environment" {
  description = "Map of environment variables for the primary container. Key is the variable name, value is the plain-text value. For secrets, use the 'secrets' variable instead."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Map of secrets to inject as environment variables. Key is the env var name, value is the Secrets Manager ARN or SSM Parameter ARN. Requires corresponding entries in secrets_arns or ssm_parameter_arns."
  type        = map(string)
  default     = {}
}

variable "container_health_check" {
  description = "Container-level health check (Docker HEALTHCHECK). Separate from ALB health checks. Useful for non-HTTP health checks."
  type = object({
    command      = list(string)
    interval     = optional(number, 30)
    timeout      = optional(number, 5)
    retries      = optional(number, 3)
    start_period = optional(number, 60)
  })
  default = null
}

variable "sidecar_containers" {
  description = "Additional container definitions to include in the task (e.g., log routers, proxies). Each entry is a full container definition object."
  type        = list(any)
  default     = []
}

########################################
# IAM -- Execution Role Extras
########################################

variable "secrets_arns" {
  description = "ARNs of Secrets Manager secrets the execution role needs to read. Grants secretsmanager:GetSecretValue."
  type        = list(string)
  default     = []
}

variable "ssm_parameter_arns" {
  description = "ARNs of SSM Parameter Store parameters the execution role needs to read. Grants ssm:GetParameters."
  type        = list(string)
  default     = []
}

########################################
# IAM -- Task Role (Application)
########################################

variable "task_policy_arns" {
  description = "List of IAM policy ARNs to attach to the task role. These permissions are available to your application code."
  type        = list(string)
  default     = []
}

variable "task_inline_policy" {
  description = "JSON IAM policy document to attach inline to the task role. Use for one-off permissions specific to this service."
  type        = string
  default     = null
}

########################################
# Service Configuration
########################################

variable "desired_count" {
  description = "Initial number of tasks to run. Ignored after first deploy if auto-scaling is enabled (desired_count is managed by auto-scaling)."
  type        = number
  default     = 1
}

variable "capacity_provider_strategy" {
  description = "Capacity provider strategy for the service. Overrides launch_type when set. Use to mix Fargate and Fargate Spot, or EC2 capacity providers."
  type = list(object({
    capacity_provider = string
    weight            = optional(number, 1)
    base              = optional(number, 0)
  }))
  default = []
}

variable "enable_execute_command" {
  description = "Enable ECS Exec for the service (interactive shell into running containers). Adds SSM permissions to the task role."
  type        = bool
  default     = false
}

########################################
# Load Balancer
########################################

variable "target_group_arn" {
  description = "ARN of an ALB/NLB target group to register tasks with. Null for services without a load balancer (e.g., workers, scheduled tasks)."
  type        = string
  default     = null
}

variable "health_check_grace_period" {
  description = "Seconds to wait before checking ALB health for new tasks. Increase for slow-starting containers. Only applies when target_group_arn is set."
  type        = number
  default     = 60
}

########################################
# Service Connect
########################################

variable "service_connect_namespace_arn" {
  description = "ARN of the Cloud Map namespace for Service Connect. Null to disable. Get from ecs-cluster module's service_connect_namespace_arn output."
  type        = string
  default     = null
}

########################################
# Deployment
########################################

variable "deployment_maximum_percent" {
  description = "Upper limit on the number of tasks (as a percent of desired_count) that can run during a deployment. 200 = full blue/green overlap."
  type        = number
  default     = 200
}

variable "deployment_minimum_healthy_percent" {
  description = "Lower limit on the number of tasks that must remain running during a deployment. 100 = no task reduction during deploy."
  type        = number
  default     = 100
}

variable "enable_circuit_breaker" {
  description = "Enable deployment circuit breaker. Stops rolling out a broken deployment after repeated task launch failures."
  type        = bool
  default     = true
}

variable "enable_circuit_breaker_rollback" {
  description = "Automatically roll back to the previous task definition when the circuit breaker trips."
  type        = bool
  default     = true
}

########################################
# Auto Scaling
########################################

variable "enable_autoscaling" {
  description = "Enable Application Auto Scaling for the service. Adjusts desired_count based on CPU and/or memory utilization."
  type        = bool
  default     = false
}

variable "autoscaling_min_capacity" {
  description = "Minimum number of tasks when auto-scaling is enabled."
  type        = number
  default     = 1
}

variable "autoscaling_max_capacity" {
  description = "Maximum number of tasks when auto-scaling is enabled."
  type        = number
  default     = 4
}

variable "autoscaling_cpu_target" {
  description = "Target average CPU utilization (%) for auto-scaling. Null to disable CPU-based scaling."
  type        = number
  default     = 70
}

variable "autoscaling_memory_target" {
  description = "Target average memory utilization (%) for auto-scaling. Null to disable memory-based scaling."
  type        = number
  default     = null
}

variable "autoscaling_scale_in_cooldown" {
  description = "Seconds to wait after a scale-in before another scale-in can occur."
  type        = number
  default     = 300
}

variable "autoscaling_scale_out_cooldown" {
  description = "Seconds to wait after a scale-out before another scale-out can occur."
  type        = number
  default     = 60
}

########################################
# Logging
########################################

variable "log_retention_days" {
  description = "Number of days to retain container logs in CloudWatch."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "Must be a valid CloudWatch Logs retention value."
  }
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with module default tags."
  type        = map(string)
  default     = {}
}
