# ECS Cluster Module

Creates an Amazon ECS cluster with Fargate and optional EC2 capacity providers, CloudWatch Container Insights, ECS Exec audit logging, and Service Connect namespace for service-to-service communication.

## Cost Summary

**Cluster overhead (no compute):**
- **ECS Cluster**: Free -- no control plane charge
- **Container Insights**: ~$0.30/metric/mo (15 metrics/service). Small cluster: $5-15/mo, large: $50-150/mo
- **ECS Exec Logging**: ~$0.50/GB ingestion. Typical: $1-5/mo
- **Service Connect (Cloud Map)**: $0.10/instance/mo + $0.40/million discovery calls. Typical: $1-10/mo

**Typical setups**: Dev: $0/mo | Staging: $10-25/mo | Prod: $20-60/mo. Compute (Fargate/EC2) costs are per-task in the ecs-service module.

## Usage Example

```hcl
module "ecs_cluster" {
  source = "./modules/ecs-cluster"

  name_prefix = "myapp-prod"

  # Capacity providers
  enable_fargate      = true
  enable_fargate_spot = false  # No Spot interruptions in production

  default_capacity_provider_strategy = [{
    capacity_provider = "FARGATE"
    weight            = 1
    base              = 1
  }]

  # Observability
  enable_container_insights      = true
  enable_execute_command_logging = true
  log_retention_days             = 90

  # Service Connect for internal service communication
  enable_service_connect = true

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
```

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
