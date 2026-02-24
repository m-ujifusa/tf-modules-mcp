########################################
# Application Load Balancer Module
########################################
#
# Approximate monthly costs (us-east-1):
#   ALB:                $16.20/mo (fixed)
#   LCU usage:          $0.008/LCU-hour (~$5–50/mo depending on traffic)
#   Total typical:      $20–70/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "alb"
  })
}

########################################
# ALB
########################################

resource "aws_lb" "this" {
  name               = "${var.name_prefix}-alb"
  internal           = var.internal
  load_balancer_type = "application"
  security_groups    = var.security_group_ids
  subnets            = var.subnet_ids

  enable_deletion_protection = var.enable_deletion_protection
  enable_http2               = true
  idle_timeout               = var.idle_timeout

  dynamic "access_logs" {
    for_each = var.access_logs_bucket != null ? [1] : []
    content {
      bucket  = var.access_logs_bucket
      prefix  = "${var.name_prefix}-alb"
      enabled = true
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-alb"
  })
}

########################################
# Target Groups
########################################

resource "aws_lb_target_group" "this" {
  for_each = { for tg in var.target_groups : tg.name => tg }

  name        = "${var.name_prefix}-${each.key}"
  port        = each.value.port
  protocol    = lookup(each.value, "protocol", "HTTP")
  vpc_id      = var.vpc_id
  target_type = lookup(each.value, "target_type", "ip")

  deregistration_delay = lookup(each.value, "deregistration_delay", 30)

  health_check {
    enabled             = true
    path                = lookup(each.value, "health_check_path", "/health")
    port                = "traffic-port"
    protocol            = lookup(each.value, "protocol", "HTTP")
    healthy_threshold   = lookup(each.value, "healthy_threshold", 3)
    unhealthy_threshold = lookup(each.value, "unhealthy_threshold", 3)
    timeout             = lookup(each.value, "health_check_timeout", 5)
    interval            = lookup(each.value, "health_check_interval", 30)
    matcher             = lookup(each.value, "health_check_matcher", "200-299")
  }

  dynamic "stickiness" {
    for_each = lookup(each.value, "stickiness_enabled", false) ? [1] : []
    content {
      type            = "lb_cookie"
      cookie_duration = lookup(each.value, "stickiness_duration", 86400)
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.key}"
  })
}

########################################
# HTTP Listener (redirect to HTTPS)
########################################

resource "aws_lb_listener" "http" {
  count = var.certificate_arn != null ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = local.common_tags
}

########################################
# HTTPS Listener
########################################

resource "aws_lb_listener" "https" {
  count = var.certificate_arn != null ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = var.ssl_policy
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this[var.default_target_group].arn
  }

  tags = local.common_tags
}

########################################
# HTTP-only Listener (when no cert)
########################################

resource "aws_lb_listener" "http_only" {
  count = var.certificate_arn == null ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this[var.default_target_group].arn
  }

  tags = local.common_tags
}

########################################
# Listener Rules
########################################

resource "aws_lb_listener_rule" "this" {
  for_each = { for rule in var.listener_rules : rule.priority => rule }

  listener_arn = var.certificate_arn != null ? aws_lb_listener.https[0].arn : aws_lb_listener.http_only[0].arn
  priority     = each.key

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this[each.value.target_group].arn
  }

  dynamic "condition" {
    for_each = lookup(each.value, "path_patterns", null) != null ? [1] : []
    content {
      path_pattern {
        values = each.value.path_patterns
      }
    }
  }

  dynamic "condition" {
    for_each = lookup(each.value, "host_headers", null) != null ? [1] : []
    content {
      host_header {
        values = each.value.host_headers
      }
    }
  }

  tags = local.common_tags
}
