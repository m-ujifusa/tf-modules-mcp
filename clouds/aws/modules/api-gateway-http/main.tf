########################################
# API Gateway HTTP (v2) Module
########################################
#
# Approximate monthly costs (us-east-1):
#   First 300M calls/mo:   $1.00/million  (71% cheaper than REST)
#   Next 700M calls/mo:    $0.90/million
#   Data out:              $0.09/GB
#
# HTTP API v2 advantages over REST:
#   - Cheaper per-call pricing
#   - Built-in JWT/OIDC authorizers (no Lambda)
#   - Auto-deploy on change
#   - Native Lambda + ALB integrations
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "api-gateway-http"
  })
}

########################################
# HTTP API
########################################

resource "aws_apigatewayv2_api" "this" {
  name          = "${var.name_prefix}-http-api"
  protocol_type = "HTTP"
  description   = var.description

  dynamic "cors_configuration" {
    for_each = var.cors != null ? [var.cors] : []
    content {
      allow_credentials = lookup(cors_configuration.value, "allow_credentials", false)
      allow_headers     = lookup(cors_configuration.value, "allow_headers", ["*"])
      allow_methods     = lookup(cors_configuration.value, "allow_methods", ["*"])
      allow_origins     = cors_configuration.value.allow_origins
      expose_headers    = lookup(cors_configuration.value, "expose_headers", [])
      max_age           = lookup(cors_configuration.value, "max_age", 300)
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-http-api"
  })
}

########################################
# Stage
########################################

resource "aws_apigatewayv2_stage" "this" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = var.stage_name
  auto_deploy = var.auto_deploy

  dynamic "access_log_settings" {
    for_each = var.access_log_destination_arn != null ? [1] : []
    content {
      destination_arn = var.access_log_destination_arn
    }
  }

  default_route_settings {
    throttling_burst_limit = var.throttling_burst_limit
    throttling_rate_limit  = var.throttling_rate_limit
    logging_level          = "INFO"
    detailed_metrics_enabled = var.enable_detailed_metrics
  }

  tags = local.common_tags
}

########################################
# JWT Authorizer
########################################

resource "aws_apigatewayv2_authorizer" "jwt" {
  for_each = { for a in var.jwt_authorizers : a.name => a }

  api_id           = aws_apigatewayv2_api.this.id
  authorizer_type  = "JWT"
  identity_sources = ["$request.header.Authorization"]
  name             = each.key

  jwt_configuration {
    audience = each.value.audience
    issuer   = each.value.issuer
  }
}

########################################
# Integrations
########################################

resource "aws_apigatewayv2_integration" "this" {
  for_each = { for i in var.integrations : i.id => i }

  api_id             = aws_apigatewayv2_api.this.id
  integration_type   = lookup(each.value, "type", "AWS_PROXY")
  integration_uri    = each.value.uri
  integration_method = lookup(each.value, "method", "POST")
  payload_format_version = lookup(each.value, "payload_format_version", "2.0")
}

########################################
# Routes
########################################

resource "aws_apigatewayv2_route" "this" {
  for_each = { for r in var.routes : "${r.method} ${r.path}" => r }

  api_id    = aws_apigatewayv2_api.this.id
  route_key = "${each.value.method} ${each.value.path}"
  target    = "integrations/${aws_apigatewayv2_integration.this[each.value.integration_id].id}"

  authorization_type = lookup(each.value, "authorizer", null) != null ? "JWT" : "NONE"
  authorizer_id      = lookup(each.value, "authorizer", null) != null ? aws_apigatewayv2_authorizer.jwt[each.value.authorizer].id : null
}

########################################
# Custom Domain
########################################

resource "aws_apigatewayv2_domain_name" "this" {
  count = var.domain_name != null ? 1 : 0

  domain_name = var.domain_name

  domain_name_configuration {
    certificate_arn = var.certificate_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }

  tags = local.common_tags
}

resource "aws_apigatewayv2_api_mapping" "this" {
  count = var.domain_name != null ? 1 : 0

  api_id      = aws_apigatewayv2_api.this.id
  domain_name = aws_apigatewayv2_domain_name.this[0].id
  stage       = aws_apigatewayv2_stage.this.id
  api_mapping_key = var.base_path
}
