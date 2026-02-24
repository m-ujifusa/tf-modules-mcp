########################################
# API Gateway REST (v1) Module
########################################
#
# Approximate monthly costs (us-east-1):
#   First 333M calls/mo:   $3.50/million
#   Next 667M calls/mo:    $2.80/million
#   Cache (0.5GB):         $14.40/mo
#   Cache (6.1GB):         $99.50/mo
#   Data out:              $0.09/GB
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "api-gateway-rest"
  })
}

########################################
# REST API
########################################

resource "aws_api_gateway_rest_api" "this" {
  name        = "${var.name_prefix}-api"
  description = var.description

  endpoint_configuration {
    types = [var.endpoint_type]
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-api"
  })
}

########################################
# Deployment
########################################

resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id

  triggers = {
    redeployment = var.redeployment_trigger
  }

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# Stage
########################################

resource "aws_api_gateway_stage" "this" {
  deployment_id = aws_api_gateway_deployment.this.id
  rest_api_id   = aws_api_gateway_rest_api.this.id
  stage_name    = var.stage_name

  # Caching
  cache_cluster_enabled = var.cache_cluster_size != null
  cache_cluster_size    = var.cache_cluster_size

  # Access logging
  dynamic "access_log_settings" {
    for_each = var.access_log_destination_arn != null ? [1] : []
    content {
      destination_arn = var.access_log_destination_arn
    }
  }

  xray_tracing_enabled = var.enable_xray_tracing

  tags = local.common_tags
}

########################################
# Method Settings (logging, throttling)
########################################

resource "aws_api_gateway_method_settings" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  stage_name  = aws_api_gateway_stage.this.stage_name
  method_path = "*/*"

  settings {
    metrics_enabled        = true
    logging_level          = var.logging_level
    data_trace_enabled     = var.logging_level == "INFO"
    throttling_burst_limit = var.throttling_burst_limit
    throttling_rate_limit  = var.throttling_rate_limit
  }
}

########################################
# Authorizers
########################################

resource "aws_api_gateway_authorizer" "this" {
  for_each = { for a in var.authorizers : a.name => a }

  name                   = each.key
  rest_api_id            = aws_api_gateway_rest_api.this.id
  type                   = lookup(each.value, "type", "TOKEN")
  authorizer_uri         = lookup(each.value, "authorizer_uri", null)
  identity_source        = lookup(each.value, "identity_source", "method.request.header.Authorization")
  authorizer_result_ttl_in_seconds = lookup(each.value, "ttl_seconds", 300)
}

########################################
# Usage Plans + API Keys
########################################

resource "aws_api_gateway_usage_plan" "this" {
  for_each = { for p in var.usage_plans : p.name => p }

  name = each.key

  api_stages {
    api_id = aws_api_gateway_rest_api.this.id
    stage  = aws_api_gateway_stage.this.stage_name
  }

  dynamic "throttle_settings" {
    for_each = lookup(each.value, "burst_limit", null) != null ? [1] : []
    content {
      burst_limit = each.value.burst_limit
      rate_limit  = each.value.rate_limit
    }
  }

  dynamic "quota_settings" {
    for_each = lookup(each.value, "quota_limit", null) != null ? [1] : []
    content {
      limit  = each.value.quota_limit
      period = lookup(each.value, "quota_period", "MONTH")
    }
  }

  tags = local.common_tags
}

########################################
# Custom Domain
########################################

resource "aws_api_gateway_domain_name" "this" {
  count = var.domain_name != null ? 1 : 0

  domain_name              = var.domain_name
  regional_certificate_arn = var.certificate_arn

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = local.common_tags
}

resource "aws_api_gateway_base_path_mapping" "this" {
  count = var.domain_name != null ? 1 : 0

  api_id      = aws_api_gateway_rest_api.this.id
  stage_name  = aws_api_gateway_stage.this.stage_name
  domain_name = aws_api_gateway_domain_name.this[0].domain_name
  base_path   = var.base_path
}
