########################################
# API Gateway REST -- Example Configurations
########################################
#
# | Configuration                       | Cost/mo (1M calls) | Use case              |
# |-------------------------------------|--------------------|-----------------------|
# | Regional, no cache                  | ~$3.50             | Standard REST API     |
# | Regional + 0.5GB cache              | ~$17.90            | Read-heavy API        |
# | Edge-optimized (CloudFront)         | ~$3.50 + CF costs  | Global low-latency    |
#

########################################
# Standard Regional API
########################################

module "api" {
  source = "../"

  name_prefix   = "myapp-prod"
  stage_name    = "v1"
  endpoint_type = "REGIONAL"

  enable_xray_tracing = true
  logging_level       = "ERROR"

  domain_name     = "api.example.com"
  certificate_arn = module.cert.certificate_arn

  tags = { Environment = "production" }
}

# Route 53 alias to custom domain
resource "aws_route53_record" "api" {
  zone_id = module.dns.public_zone_id
  name    = "api.example.com"
  type    = "A"

  alias {
    name                   = module.api.custom_domain_regional_hostname
    zone_id                = "Z1UJRXOUMOOFQ8"  # API GW regional hosted zone for us-east-1
    evaluate_target_health = false
  }
}

########################################
# API with usage plans (rate limiting by tier)
########################################

module "api_tiered" {
  source = "../"

  name_prefix = "myapp-prod"
  stage_name  = "v1"

  usage_plans = [
    {
      name        = "free"
      burst_limit = 10
      rate_limit  = 5
      quota_limit = 1000
    },
    {
      name        = "pro"
      burst_limit = 500
      rate_limit  = 100
      quota_limit = 100000
    }
  ]

  tags = { Environment = "production" }
}
