########################################
# ECS Cluster Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, cluster overhead only):
#
# | Configuration                    | Insights | Exec Logs | Service Connect | Total      |
# |----------------------------------|----------|-----------|-----------------|------------|
# | Dev (Fargate only, minimal)      | $0       | $0        | $0              | $0/mo      |
# | Staging (insights, exec logs)    | $5-15    | $1-5      | $0              | ~$10-25/mo |
# | Prod (insights, exec, connect)   | $10-50   | $1-5      | $1-10           | ~$20-60/mo |
#
# Compute costs (Fargate/EC2 per-task) are separate -- see ecs-service module.
#

########################################
# Dev -- $0/mo cluster overhead
########################################
# Fargate-only, no extras. Just a cluster that runs tasks.
# Good for: development, personal projects, learning.

module "ecs_dev" {
  source = "../"

  name_prefix = "myapp-dev"

  enable_fargate      = true
  enable_fargate_spot = true

  default_capacity_provider_strategy = [{
    capacity_provider = "FARGATE_SPOT"
    weight            = 1
    base              = 0
  }]

  enable_container_insights      = false
  enable_execute_command_logging = false

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$10-25/mo cluster overhead
########################################
# Fargate with insights and exec logging for debugging.
# Good for: staging, QA, pre-production.

module "ecs_staging" {
  source = "../"

  name_prefix = "myapp-staging"

  enable_fargate      = true
  enable_fargate_spot = true

  default_capacity_provider_strategy = [
    {
      capacity_provider = "FARGATE"
      weight            = 1
      base              = 1
    },
    {
      capacity_provider = "FARGATE_SPOT"
      weight            = 3
      base              = 0
    },
  ]

  enable_container_insights      = true
  enable_execute_command_logging = true
  log_retention_days             = 14

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$20-60/mo cluster overhead
########################################
# Full observability, exec logging, and Service Connect for
# service-to-service communication without an ALB per internal service.
# Good for: production workloads, microservices architectures.

module "ecs_prod" {
  source = "../"

  name_prefix = "myapp-prod"

  enable_fargate      = true
  enable_fargate_spot = false # Avoid Spot interruptions in production

  default_capacity_provider_strategy = [{
    capacity_provider = "FARGATE"
    weight            = 1
    base              = 1
  }]

  enable_container_insights      = true
  enable_execute_command_logging = true
  log_retention_days             = 90

  enable_service_connect = true

  tags = {
    Environment = "production"
  }
}

########################################
# Hybrid (Fargate + EC2) -- cluster overhead + EC2 costs
########################################
# Adds an EC2 capacity provider backed by an existing ASG.
# Use for GPU workloads, specific instance requirements, or cost
# optimization with Reserved/Savings Plans.

module "ecs_hybrid" {
  source = "../"

  name_prefix = "myapp-ml"

  enable_fargate      = true
  enable_fargate_spot = true

  ec2_capacity_providers = {
    gpu = {
      auto_scaling_group_arn         = "arn:aws:autoscaling:us-east-1:123456789012:autoScalingGroup:xxx:autoScalingGroupName/myapp-ml-gpu"
      managed_termination_protection = true
      managed_scaling_enabled        = true
      target_capacity_percent        = 100
    }
  }

  default_capacity_provider_strategy = [
    {
      capacity_provider = "FARGATE"
      weight            = 1
      base              = 0
    },
    {
      capacity_provider = "myapp-ml-gpu"
      weight            = 0
      base              = 0
    },
  ]

  enable_container_insights = true

  tags = {
    Environment = "production"
    Workload    = "ml-inference"
  }
}
