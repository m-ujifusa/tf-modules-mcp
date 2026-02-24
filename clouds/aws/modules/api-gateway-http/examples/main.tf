########################################
# API Gateway HTTP (v2) -- Example Configurations
########################################
#
# | Configuration                         | Cost/mo (1M calls) | Use case                  |
# |---------------------------------------|--------------------|---------------------------|
# | Default stage, Lambda proxy           | ~$1.00             | Simple Lambda API         |
# | Custom domain + JWT auth              | ~$1.00 + ACM       | SPA backend               |
# | CORS + multiple routes                | ~$1.50             | Frontend-facing REST API  |
#

########################################
# Lambda proxy -- Simplest setup
########################################

module "api" {
  source = "../"

  name_prefix = "myapp-prod"
  stage_name  = "$default"
  auto_deploy = true

  integrations = [
    {
      id   = "lambda-main"
      uri  = module.lambda.lambda_invoke_arn
      type = "AWS_PROXY"
    }
  ]

  routes = [
    { method = "ANY", path = "/{proxy+}", integration_id = "lambda-main" }
  ]

  tags = { Environment = "production" }
}

# Allow API GW to invoke Lambda
resource "aws_lambda_permission" "api" {
  statement_id  = "AllowAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${module.api.execution_arn}/*/*"
}

########################################
# With JWT auth + custom domain + CORS
########################################

module "api_secure" {
  source = "../"

  name_prefix = "myapp-prod"
  stage_name  = "$default"

  cors = {
    allow_origins = ["https://app.example.com"]
    allow_methods = ["GET", "POST", "PUT", "DELETE"]
    allow_headers = ["Content-Type", "Authorization"]
  }

  jwt_authorizers = [
    {
      name     = "cognito"
      issuer   = "https://cognito-idp.us-east-1.amazonaws.com/${var.cognito_pool_id}"
      audience = [var.cognito_client_id]
    }
  ]

  integrations = [
    {
      id  = "users-lambda"
      uri = module.lambda_users.lambda_invoke_arn
    },
    {
      id  = "orders-lambda"
      uri = module.lambda_orders.lambda_invoke_arn
    }
  ]

  routes = [
    {
      method         = "GET"
      path           = "/users"
      integration_id = "users-lambda"
      authorizer     = "cognito"
    },
    {
      method         = "POST"
      path           = "/orders"
      integration_id = "orders-lambda"
      authorizer     = "cognito"
    }
  ]

  domain_name     = "api.example.com"
  certificate_arn = module.cert.certificate_arn

  tags = { Environment = "production" }
}

resource "aws_route53_record" "api" {
  zone_id = module.dns.public_zone_id
  name    = "api.example.com"
  type    = "A"

  alias {
    name                   = module.api_secure.custom_domain_target
    zone_id                = module.api_secure.custom_domain_hosted_zone_id
    evaluate_target_health = false
  }
}
