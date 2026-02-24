########################################
# ECS Service Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1, Fargate on-demand, 24/7):
#
# | Configuration              | Task Size       | Count | Compute    | Logs   | Total/mo     |
# |----------------------------|-----------------|-------|------------|--------|--------------|
# | Dev (minimal)              | 0.25 vCPU/0.5GB | 1     | $8.90      | $2-5   | ~$11-14      |
# | Web API (small)            | 0.5 vCPU/1GB    | 2     | $35.60     | $5-10  | ~$41-46      |
# | Web API (production, HA)   | 1 vCPU/2GB      | 2-4   | $71-142    | $10-30 | ~$81-172     |
# | Worker (background jobs)   | 1 vCPU/2GB      | 1-2   | $35.55-71  | $5-15  | ~$41-86      |
# | Fargate Spot (~70% off)    | 1 vCPU/2GB      | 2     | ~$21       | $5-10  | ~$26-31      |
#
# ARM64 (Graviton) is ~20% cheaper than X86_64 -- default in this module.
#

########################################
# Dev -- ~$11-14/mo
########################################
# Smallest Fargate task, single replica, Spot for cost savings.
# Good for: development, personal projects.

module "service_dev" {
  source = "../"

  name_prefix  = "myapp-dev-api"
  cluster_arn  = module.ecs_cluster.cluster_arn
  cluster_name = module.ecs_cluster.cluster_name

  # Networking
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  # Container
  container_image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:latest"
  cpu             = 256
  memory          = 512

  port_mappings = [{
    container_port = 8080
    name           = "http"
  }]

  environment = {
    APP_ENV   = "development"
    LOG_LEVEL = "debug"
  }

  # Use Spot for dev
  capacity_provider_strategy = [{
    capacity_provider = "FARGATE_SPOT"
    weight            = 1
    base              = 1
  }]

  desired_count          = 1
  enable_execute_command = true

  ingress_rules = [{
    from_port                = 8080
    to_port                  = 8080
    source_security_group_id = module.alb.security_group_id
    description              = "ALB to container"
  }]

  target_group_arn = module.alb.target_group_arns["api"]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production Web API -- ~$81-172/mo
########################################
# HA with auto-scaling, circuit breaker, ALB integration.
# Good for: production APIs, web backends.

module "service_prod_api" {
  source = "../"

  name_prefix  = "myapp-prod-api"
  cluster_arn  = module.ecs_cluster.cluster_arn
  cluster_name = module.ecs_cluster.cluster_name

  # Networking
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  # Container
  container_image  = "123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:v1.2.3"
  cpu              = 1024
  memory           = 2048
  cpu_architecture = "ARM64"

  port_mappings = [{
    container_port = 8080
    name           = "http"
  }]

  environment = {
    APP_ENV   = "production"
    LOG_LEVEL = "info"
  }

  secrets = {
    DB_PASSWORD = "arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db-password-AbCdEf"
    API_KEY     = "arn:aws:ssm:us-east-1:123456789012:parameter/myapp/api-key"
  }

  secrets_arns       = ["arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db-password-AbCdEf"]
  ssm_parameter_arns = ["arn:aws:ssm:us-east-1:123456789012:parameter/myapp/api-key"]

  container_health_check = {
    command = ["CMD-SHELL", "curl -f http://localhost:8080/health || exit 1"]
  }

  # Service config
  desired_count          = 2
  enable_execute_command = true
  enable_circuit_breaker = true

  # ALB
  ingress_rules = [{
    from_port                = 8080
    to_port                  = 8080
    source_security_group_id = module.alb.security_group_id
    description              = "ALB to container"
  }]

  target_group_arn          = module.alb.target_group_arns["api"]
  health_check_grace_period = 120

  # Auto-scaling
  enable_autoscaling        = true
  autoscaling_min_capacity  = 2
  autoscaling_max_capacity  = 8
  autoscaling_cpu_target    = 70
  autoscaling_memory_target = 80

  # Logging
  log_retention_days = 90

  # IAM -- let the app access S3 and DynamoDB
  task_policy_arns = [
    "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess",
  ]

  tags = {
    Environment = "production"
    Service     = "api"
  }
}

########################################
# Background Worker -- ~$41-86/mo
########################################
# No ALB, no port mappings needed. Processes SQS messages.
# Good for: queue consumers, batch processors, cron jobs.

module "service_worker" {
  source = "../"

  name_prefix  = "myapp-prod-worker"
  cluster_arn  = module.ecs_cluster.cluster_arn
  cluster_name = module.ecs_cluster.cluster_name

  # Networking
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  # Container
  container_image  = "123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp-worker:latest"
  cpu              = 1024
  memory           = 2048
  cpu_architecture = "ARM64"

  port_mappings = [] # No ports -- it's a worker

  environment = {
    QUEUE_URL = "https://sqs.us-east-1.amazonaws.com/123456789012/myapp-jobs"
  }

  # No ALB
  target_group_arn = null

  # Auto-scale based on SQS queue depth (use custom metric, not built-in CPU/memory)
  desired_count      = 1
  enable_autoscaling = false # Handle externally with SQS-based scaling

  # Let the worker read from SQS
  task_inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "sqs:ReceiveMessage",
        "sqs:DeleteMessage",
        "sqs:GetQueueAttributes",
      ]
      Resource = "arn:aws:sqs:us-east-1:123456789012:myapp-jobs"
    }]
  })

  tags = {
    Environment = "production"
    Service     = "worker"
  }
}

########################################
# Fargate Spot (cost-optimized) -- ~$26-31/mo
########################################
# Same task on Spot for ~70% savings. Tasks can be interrupted.
# Good for: batch processing, dev/staging, stateless workers.

module "service_spot" {
  source = "../"

  name_prefix  = "myapp-staging-api"
  cluster_arn  = module.ecs_cluster.cluster_arn
  cluster_name = module.ecs_cluster.cluster_name

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  container_image  = "123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:latest"
  cpu              = 1024
  memory           = 2048
  cpu_architecture = "ARM64"

  capacity_provider_strategy = [
    {
      capacity_provider = "FARGATE_SPOT"
      weight            = 4
      base              = 0
    },
    {
      capacity_provider = "FARGATE"
      weight            = 1
      base              = 1 # Always keep 1 on-demand for availability
    },
  ]

  desired_count = 2

  ingress_rules = [{
    from_port                = 8080
    to_port                  = 8080
    source_security_group_id = module.alb.security_group_id
    description              = "ALB to container"
  }]

  target_group_arn = module.alb.target_group_arns["api"]

  tags = {
    Environment = "staging"
  }
}
