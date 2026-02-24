########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# Fargate pricing (per-task, billed per second, 1-min minimum):
#   vCPU:  $0.04048/vCPU-hour  (~$29.15/vCPU-month)
#   Memory: $0.004445/GB-hour   (~$3.20/GB-month)
#
# Fargate Spot (~70% discount):
#   vCPU:  $0.01334/vCPU-hour  (~$9.60/vCPU-month)
#   Memory: $0.001465/GB-hour   (~$1.06/GB-month)
#
# Common task sizes (Fargate, on-demand, 24/7):
#   0.25 vCPU / 0.5 GB:   ~$8.90/mo
#   0.5 vCPU / 1 GB:      ~$17.80/mo
#   1 vCPU / 2 GB:        ~$35.55/mo
#   2 vCPU / 4 GB:        ~$71.10/mo
#   4 vCPU / 8 GB:        ~$142.20/mo
#
# With desired_count=2 (HA):  multiply above by 2
# With auto-scaling (1-4):    cost varies between 1x and 4x
#
# ALB target group:  No additional charge (ALB costs are in the alb module)
# CloudWatch logs:   ~$0.50/GB ingestion + $0.03/GB/mo storage
#   Typical app:     $2-10/mo
#   Verbose app:     $20-50/mo
#
# Service discovery (Cloud Map): $0.10/instance/mo + API call charges
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "ecs-service"
  })

  # Build log configuration for the main container
  log_configuration = {
    logDriver = "awslogs"
    options = {
      "awslogs-group"         = aws_cloudwatch_log_group.this.name
      "awslogs-region"        = data.aws_region.current.name
      "awslogs-stream-prefix" = var.name_prefix
    }
  }
}

data "aws_region" "current" {}

########################################
# CloudWatch Log Group
########################################

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/ecs/${var.cluster_name}/${var.name_prefix}"
  retention_in_days = var.log_retention_days

  tags = local.common_tags
}

########################################
# IAM Role -- Task Execution
########################################
# Used by the ECS agent to pull images, push logs, and retrieve secrets.
# This is NOT the role your application code assumes.

resource "aws_iam_role" "execution" {
  name = "${var.name_prefix}-ecs-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Allow pulling images from ECR and reading secrets/parameters
resource "aws_iam_role_policy" "execution_extras" {
  count = length(var.secrets_arns) > 0 || length(var.ssm_parameter_arns) > 0 ? 1 : 0

  name = "${var.name_prefix}-execution-extras"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      length(var.secrets_arns) > 0 ? [{
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = var.secrets_arns
      }] : [],
      length(var.ssm_parameter_arns) > 0 ? [{
        Effect   = "Allow"
        Action   = ["ssm:GetParameters"]
        Resource = var.ssm_parameter_arns
      }] : [],
    )
  })
}

########################################
# IAM Role -- Task (Application)
########################################
# The role your application code assumes. Add permissions for
# S3, DynamoDB, SQS, etc. via task_policy_arns or task_inline_policy.

resource "aws_iam_role" "task" {
  name = "${var.name_prefix}-ecs-task"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "task" {
  for_each = toset(var.task_policy_arns)

  role       = aws_iam_role.task.name
  policy_arn = each.value
}

resource "aws_iam_role_policy" "task_inline" {
  count = var.task_inline_policy != null ? 1 : 0

  name   = "${var.name_prefix}-task-inline"
  role   = aws_iam_role.task.id
  policy = var.task_inline_policy
}

# ECS Exec requires SSM permissions on the task role
resource "aws_iam_role_policy" "task_exec" {
  count = var.enable_execute_command ? 1 : 0

  name = "${var.name_prefix}-ecs-exec"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel",
      ]
      Resource = "*"
    }]
  })
}

########################################
# Task Definition
########################################

resource "aws_ecs_task_definition" "this" {
  family                   = var.name_prefix
  requires_compatibilities = [var.launch_type]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  runtime_platform {
    operating_system_family = var.operating_system_family
    cpu_architecture        = var.cpu_architecture
  }

  container_definitions = jsonencode(concat(
    [{
      name      = var.container_name != null ? var.container_name : var.name_prefix
      image     = var.container_image
      cpu       = var.container_cpu
      memory    = var.container_memory
      essential = true

      portMappings = [for p in var.port_mappings : {
        containerPort = p.container_port
        hostPort      = p.container_port
        protocol      = p.protocol
        name          = p.name != null ? p.name : tostring(p.container_port)
      }]

      environment = [for k, v in var.environment : {
        name  = k
        value = v
      }]

      secrets = [for k, v in var.secrets : {
        name      = k
        valueFrom = v
      }]

      logConfiguration = local.log_configuration

      healthCheck = var.container_health_check != null ? {
        command     = var.container_health_check.command
        interval    = var.container_health_check.interval
        timeout     = var.container_health_check.timeout
        retries     = var.container_health_check.retries
        startPeriod = var.container_health_check.start_period
      } : null
    }],
    var.sidecar_containers,
  ))

  tags = local.common_tags
}

########################################
# Security Group
########################################

resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-ecs-service"
  description = "Security group for ${var.name_prefix} ECS service"
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-ecs-service"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "ingress" {
  for_each = { for idx, rule in var.ingress_rules : idx => rule }

  type              = "ingress"
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  protocol          = each.value.protocol
  description       = each.value.description
  security_group_id = aws_security_group.this.id

  cidr_blocks              = each.value.cidr_blocks
  source_security_group_id = each.value.source_security_group_id
}

resource "aws_security_group_rule" "egress" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.this.id
  description       = "Allow all outbound traffic"
}

########################################
# ECS Service
########################################

resource "aws_ecs_service" "this" {
  name            = var.name_prefix
  cluster         = var.cluster_arn
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count

  launch_type = length(var.capacity_provider_strategy) == 0 ? var.launch_type : null

  dynamic "capacity_provider_strategy" {
    for_each = var.capacity_provider_strategy

    content {
      capacity_provider = capacity_provider_strategy.value.capacity_provider
      weight            = capacity_provider_strategy.value.weight
      base              = capacity_provider_strategy.value.base
    }
  }

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = concat([aws_security_group.this.id], var.additional_security_group_ids)
    assign_public_ip = var.assign_public_ip
  }

  dynamic "load_balancer" {
    for_each = var.target_group_arn != null ? [1] : []

    content {
      target_group_arn = var.target_group_arn
      container_name   = var.container_name != null ? var.container_name : var.name_prefix
      container_port   = var.port_mappings[0].container_port
    }
  }

  dynamic "service_connect_configuration" {
    for_each = var.service_connect_namespace_arn != null ? [1] : []

    content {
      enabled   = true
      namespace = var.service_connect_namespace_arn

      dynamic "service" {
        for_each = [for p in var.port_mappings : p if p.name != null]

        content {
          port_name = service.value.name
          client_alias {
            port     = service.value.container_port
            dns_name = service.value.name
          }
        }
      }
    }
  }

  enable_execute_command = var.enable_execute_command

  deployment_maximum_percent         = var.deployment_maximum_percent
  deployment_minimum_healthy_percent = var.deployment_minimum_healthy_percent
  health_check_grace_period_seconds  = var.target_group_arn != null ? var.health_check_grace_period : null

  deployment_circuit_breaker {
    enable   = var.enable_circuit_breaker
    rollback = var.enable_circuit_breaker_rollback
  }

  propagate_tags = "SERVICE"

  tags = merge(local.common_tags, {
    Name = var.name_prefix
  })

  lifecycle {
    ignore_changes = [desired_count]
  }
}

########################################
# Auto Scaling (optional)
########################################

resource "aws_appautoscaling_target" "this" {
  count = var.enable_autoscaling ? 1 : 0

  max_capacity       = var.autoscaling_max_capacity
  min_capacity       = var.autoscaling_min_capacity
  resource_id        = "service/${var.cluster_name}/${aws_ecs_service.this.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

resource "aws_appautoscaling_policy" "cpu" {
  count = var.enable_autoscaling && var.autoscaling_cpu_target != null ? 1 : 0

  name               = "${var.name_prefix}-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.this[0].resource_id
  scalable_dimension = aws_appautoscaling_target.this[0].scalable_dimension
  service_namespace  = aws_appautoscaling_target.this[0].service_namespace

  target_tracking_scaling_policy_configuration {
    target_value       = var.autoscaling_cpu_target
    scale_in_cooldown  = var.autoscaling_scale_in_cooldown
    scale_out_cooldown = var.autoscaling_scale_out_cooldown

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
  }
}

resource "aws_appautoscaling_policy" "memory" {
  count = var.enable_autoscaling && var.autoscaling_memory_target != null ? 1 : 0

  name               = "${var.name_prefix}-memory-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.this[0].resource_id
  scalable_dimension = aws_appautoscaling_target.this[0].scalable_dimension
  service_namespace  = aws_appautoscaling_target.this[0].service_namespace

  target_tracking_scaling_policy_configuration {
    target_value       = var.autoscaling_memory_target
    scale_in_cooldown  = var.autoscaling_scale_in_cooldown
    scale_out_cooldown = var.autoscaling_scale_out_cooldown

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }
  }
}
