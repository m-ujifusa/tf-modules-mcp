# ECS Service Module

Creates an ECS service with task definition, IAM roles, security group, CloudWatch logs, optional ALB target group registration, and auto-scaling. Supports Fargate, Fargate Spot, and EC2 launch types with flexible capacity provider strategies.

## Cost Summary

**Fargate per-task (on-demand, 24/7, ARM64):**
- 0.25 vCPU / 0.5 GB: ~$8.90/mo
- 0.5 vCPU / 1 GB: ~$17.80/mo
- 1 vCPU / 2 GB: ~$35.55/mo
- 2 vCPU / 4 GB: ~$71.10/mo

**Fargate Spot**: ~70% cheaper (tasks can be interrupted with 2-min notice)

**ARM64 (Graviton)**: ~20% cheaper than X86_64 (default in this module)

**Typical setups**: Dev (1x small): ~$11-14/mo | Prod HA (2x medium): ~$81-172/mo | Spot (2x medium): ~$26-31/mo

## Usage Example

```hcl
module "api_service" {
  source = "./modules/ecs-service"

  name_prefix  = "myapp-api"
  cluster_arn  = module.ecs_cluster.cluster_arn
  cluster_name = module.ecs_cluster.cluster_name

  # Networking
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  # Container
  container_image  = "123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:v1.0.0"
  cpu              = 1024
  memory           = 2048
  cpu_architecture = "ARM64"

  port_mappings = [{
    container_port = 8080
    name           = "http"
  }]

  environment = {
    APP_ENV = "production"
  }

  secrets = {
    DB_PASSWORD = "arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db"
  }
  secrets_arns = ["arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db"]

  # ALB integration
  ingress_rules = [{
    from_port                = 8080
    to_port                  = 8080
    source_security_group_id = module.alb.security_group_id
    description              = "ALB to container"
  }]
  target_group_arn          = module.alb.target_group_arns["api"]
  health_check_grace_period = 120

  # HA + auto-scaling
  desired_count             = 2
  enable_autoscaling        = true
  autoscaling_min_capacity  = 2
  autoscaling_max_capacity  = 8
  autoscaling_cpu_target    = 70

  # Deployment safety
  enable_circuit_breaker = true

  tags = {
    Environment = "production"
  }
}
```

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
