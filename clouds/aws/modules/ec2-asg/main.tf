########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# Costs are dominated by EC2 instances. Total = (instance cost) x (instance count).
#
# Example monthly costs for a 2-instance ASG:
#
# | Instance    | Strategy  | Per Instance | 2 Instances | Use Case                     |
# |-------------|-----------|-------------|-------------|------------------------------|
# | t3.micro    | On-Demand | $7.50       | $15         | Bastion, tiny services       |
# | t3.medium   | On-Demand | $30         | $60         | Small web apps, staging      |
# | t3.medium   | Spot      | $9-12       | $18-24      | Dev, fault-tolerant          |
# | m5.large    | On-Demand | $70         | $140        | General purpose production   |
# | m5.large    | Mixed*    | ~$50 avg    | ~$100       | 1 on-demand base + spot      |
# | c5.xlarge   | On-Demand | $124        | $248        | CPU-heavy (builds, encoding) |
#
# *Mixed: 1 on-demand ($70) + 1 spot (~$28) = ~$98 for 2 instances
#
# EBS storage: ~$0.08/GB/mo (gp3). 20 GB default = $1.60/instance.
# Data transfer: $0.09/GB outbound (first 100 GB/mo free).
#
# ASG, launch templates, scaling policies: Free
#

locals {
  full_name = "${var.name_prefix}-${var.asg_name}"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "ec2-asg"
  })
}

########################################
# IAM Role + Instance Profile
########################################

resource "aws_iam_role" "instance" {
  name = "${local.full_name}-instance"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

# SSM Session Manager access -- no SSH keys needed
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "additional" {
  count = length(var.instance_policy_arns)

  role       = aws_iam_role.instance.name
  policy_arn = var.instance_policy_arns[count.index]
}

resource "aws_iam_instance_profile" "this" {
  name = "${local.full_name}-instance"
  role = aws_iam_role.instance.name

  tags = local.common_tags
}

########################################
# Security Group
########################################

resource "aws_security_group" "instance" {
  name        = "${local.full_name}-instance"
  description = "Security group for ${local.full_name} instances"
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${local.full_name}-instance"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "egress" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.instance.id
  description       = "Allow all outbound traffic"
}

resource "aws_security_group_rule" "ingress" {
  count = length(var.ingress_rules)

  type                     = "ingress"
  from_port                = var.ingress_rules[count.index].from_port
  to_port                  = var.ingress_rules[count.index].to_port
  protocol                 = var.ingress_rules[count.index].protocol
  cidr_blocks              = var.ingress_rules[count.index].cidr_blocks
  source_security_group_id = var.ingress_rules[count.index].source_security_group_id
  security_group_id        = aws_security_group.instance.id
  description              = var.ingress_rules[count.index].description
}

########################################
# Launch Template
########################################

resource "aws_launch_template" "this" {
  name = local.full_name

  image_id      = var.ami_id
  instance_type = var.instance_type
  key_name      = var.key_name
  user_data     = var.user_data

  iam_instance_profile {
    arn = aws_iam_instance_profile.this.arn
  }

  vpc_security_group_ids = concat(
    [aws_security_group.instance.id],
    var.security_group_ids,
  )

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.root_volume_size_gb
      volume_type           = var.root_volume_type
      encrypted             = var.root_volume_encrypted
      delete_on_termination = true
    }
  }

  # IMDSv2 required -- blocks SSRF attacks against the metadata service
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  monitoring {
    enabled = true
  }

  tag_specifications {
    resource_type = "instance"

    tags = merge(local.common_tags, {
      Name = local.full_name
    })
  }

  tag_specifications {
    resource_type = "volume"

    tags = merge(local.common_tags, {
      Name = local.full_name
    })
  }

  tags = merge(local.common_tags, {
    Name = local.full_name
  })

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# Auto Scaling Group
########################################

resource "aws_autoscaling_group" "this" {
  name                = local.full_name
  desired_capacity    = var.desired_capacity
  min_size            = var.min_size
  max_size            = var.max_size
  vpc_zone_identifier = var.subnet_ids
  target_group_arns   = var.target_group_arns

  health_check_type         = var.health_check_type
  health_check_grace_period = var.health_check_grace_period

  # On-demand: simple launch template reference
  # Spot/Mixed: use mixed_instances_policy
  dynamic "launch_template" {
    for_each = var.capacity_strategy == "on-demand" ? [1] : []

    content {
      id      = aws_launch_template.this.id
      version = aws_launch_template.this.latest_version
    }
  }

  dynamic "mixed_instances_policy" {
    for_each = var.capacity_strategy != "on-demand" ? [1] : []

    content {
      launch_template {
        launch_template_specification {
          launch_template_id = aws_launch_template.this.id
          version            = aws_launch_template.this.latest_version
        }

        dynamic "override" {
          for_each = length(var.mixed_instances_override) > 0 ? var.mixed_instances_override : [var.instance_type]

          content {
            instance_type = override.value
          }
        }
      }

      instances_distribution {
        on_demand_base_capacity                  = var.capacity_strategy == "spot" ? 0 : var.on_demand_base_capacity
        on_demand_percentage_above_base_capacity = var.capacity_strategy == "spot" ? 0 : var.on_demand_percentage_above_base
        spot_allocation_strategy                 = "capacity-optimized"
      }
    }
  }

  dynamic "instance_refresh" {
    for_each = var.instance_refresh_strategy != null ? [1] : []

    content {
      strategy = var.instance_refresh_strategy
      preferences {
        min_healthy_percentage = var.instance_refresh_min_healthy
      }
    }
  }

  dynamic "tag" {
    for_each = merge(local.common_tags, {
      Name = local.full_name
    })

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    ignore_changes = [desired_capacity]
  }
}

########################################
# Scaling Policies
########################################

resource "aws_autoscaling_policy" "target_tracking_cpu" {
  count = var.enable_target_tracking ? 1 : 0

  name                   = "${local.full_name}-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.target_cpu_utilization
  }
}
