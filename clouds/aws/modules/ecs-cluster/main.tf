########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# ECS cluster:  Free (no control plane charge)
#
# Container Insights (CloudWatch):
#   Metrics:   ~$0.30/metric/mo (auto-publishes ~15 metrics per service)
#   Logs:      ~$0.50/GB ingestion + $0.03/GB storage
#   Disabled:    $0/mo
#   Small cluster (5 services):   ~$5-15/mo
#   Large cluster (50+ services): ~$50-150/mo
#
# Execute command (ECS Exec) audit logging:
#   CloudWatch: ~$0.50/GB ingestion (minimal unless heavy exec usage)
#   S3:         ~$0.023/GB storage
#   Disabled:    $0/mo
#   Typical:     $1-5/mo
#
# Service Connect namespace (Cloud Map):
#   $0.10/instance/mo + $0.40 per million discovery API calls
#   Typical:  $1-10/mo depending on service count
#
# Compute costs (Fargate / EC2) are per-task -- see ecs-service module.
#
# Total cluster overhead:
#   Dev (no insights, no exec):     $0/mo
#   Staging (insights, exec):       ~$10-25/mo
#   Prod (insights, exec, connect): ~$20-60/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "ecs-cluster"
  })
}

########################################
# ECS Cluster
########################################

resource "aws_ecs_cluster" "this" {
  name = var.name_prefix

  setting {
    name  = "containerInsights"
    value = var.enable_container_insights ? "enabled" : "disabled"
  }

  dynamic "configuration" {
    for_each = var.enable_execute_command_logging ? [1] : []

    content {
      execute_command_configuration {
        logging = "OVERRIDE"

        log_configuration {
          cloud_watch_log_group_name = aws_cloudwatch_log_group.execute_command[0].name
          s3_bucket_name             = var.execute_command_s3_bucket_name
          s3_key_prefix              = var.execute_command_s3_key_prefix
        }
      }
    }
  }

  tags = merge(local.common_tags, {
    Name = var.name_prefix
  })
}

########################################
# Capacity Providers
########################################
# Fargate and Fargate Spot are always available. EC2 capacity providers
# are attached when var.ec2_capacity_providers is non-empty.

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name = aws_ecs_cluster.this.name

  capacity_providers = concat(
    var.enable_fargate ? ["FARGATE"] : [],
    var.enable_fargate_spot ? ["FARGATE_SPOT"] : [],
    [for cp in aws_ecs_capacity_provider.ec2 : cp.name],
  )

  dynamic "default_capacity_provider_strategy" {
    for_each = var.default_capacity_provider_strategy

    content {
      capacity_provider = default_capacity_provider_strategy.value.capacity_provider
      weight            = default_capacity_provider_strategy.value.weight
      base              = default_capacity_provider_strategy.value.base
    }
  }
}

########################################
# EC2 Capacity Providers (optional)
########################################
# For workloads that need EC2 (GPUs, specific instance types, cost optimization).
# Each entry maps to an existing Auto Scaling Group.

resource "aws_ecs_capacity_provider" "ec2" {
  for_each = var.ec2_capacity_providers

  name = "${var.name_prefix}-${each.key}"

  auto_scaling_group_provider {
    auto_scaling_group_arn         = each.value.auto_scaling_group_arn
    managed_termination_protection = each.value.managed_termination_protection ? "ENABLED" : "DISABLED"

    managed_scaling {
      status                    = each.value.managed_scaling_enabled ? "ENABLED" : "DISABLED"
      target_capacity           = each.value.target_capacity_percent
      minimum_scaling_step_size = each.value.minimum_scaling_step_size
      maximum_scaling_step_size = each.value.maximum_scaling_step_size
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.key}"
  })
}

########################################
# CloudWatch Log Group -- Execute Command
########################################
# Audit logs for ECS Exec sessions. Only created if exec logging is enabled.

resource "aws_cloudwatch_log_group" "execute_command" {
  count = var.enable_execute_command_logging ? 1 : 0

  name              = "/aws/ecs/${var.name_prefix}/exec-audit"
  retention_in_days = var.log_retention_days

  tags = local.common_tags
}

########################################
# Service Connect Namespace (optional)
########################################
# Creates a Cloud Map namespace for ECS Service Connect, enabling
# service-to-service communication without a separate service mesh.

resource "aws_service_discovery_http_namespace" "this" {
  count = var.enable_service_connect ? 1 : 0

  name        = var.service_connect_namespace != null ? var.service_connect_namespace : var.name_prefix
  description = "ECS Service Connect namespace for ${var.name_prefix}"

  tags = merge(local.common_tags, {
    Name = var.name_prefix
  })
}
