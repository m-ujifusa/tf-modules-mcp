########################################
# CloudFront Distribution -- Example Configurations
########################################
#
# | Configuration                        | Cost/mo (1TB out) | Use case                  |
# |--------------------------------------|-------------------|---------------------------|
# | S3 static site (US/EU)               | ~$85              | SPA, static assets        |
# | ALB origin (global)                  | ~$95              | Dynamic web app CDN       |
# | S3 + ALB multi-origin                | ~$100             | Hybrid static + API       |
#
# Note: ACM cert for CloudFront must be in us-east-1
#

########################################
# SPA Hosting -- S3 origin with OAC
########################################

module "cf_spa" {
  source = "../"

  name_prefix = "myapp-prod"

  origins = [
    {
      origin_id   = "spa-bucket"
      domain_name = module.assets_bucket.bucket_regional_domain_name
      type        = "s3"
    }
  ]

  default_origin_id   = "spa-bucket"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  aliases         = ["app.example.com"]
  certificate_arn = module.cert_us_east_1.certificate_arn  # Must be us-east-1

  # SPA routing: return index.html for 403/404 (client-side router handles it)
  custom_error_responses = [
    { error_code = 403, response_code = 200, response_page_path = "/index.html" },
    { error_code = 404, response_code = 200, response_page_path = "/index.html" },
  ]

  tags = { Environment = "production" }
}

# S3 bucket policy granting CloudFront OAC access
data "aws_iam_policy_document" "cf_s3" {
  statement {
    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }
    actions   = ["s3:GetObject"]
    resources = ["${module.assets_bucket.bucket_arn}/*"]
    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [module.cf_spa.distribution_arn]
    }
  }
}

resource "aws_s3_bucket_policy" "cf_access" {
  bucket = module.assets_bucket.bucket_id
  policy = data.aws_iam_policy_document.cf_s3.json
}

resource "aws_route53_record" "app" {
  zone_id = module.dns.public_zone_id
  name    = "app.example.com"
  type    = "A"
  alias {
    name                   = module.cf_spa.domain_name
    zone_id                = module.cf_spa.hosted_zone_id
    evaluate_target_health = false
  }
}

########################################
# ALB origin -- CDN for dynamic app
########################################

module "cf_alb" {
  source = "../"

  name_prefix = "myapp-prod"

  origins = [
    {
      origin_id       = "alb-origin"
      domain_name     = module.alb.alb_dns_name
      type            = "custom"
      protocol_policy = "https-only"
      # Prevent direct ALB access — only allow CloudFront
      custom_headers = [
        { name = "X-Origin-Verify", value = var.origin_secret }
      ]
    }
  ]

  default_origin_id   = "alb-origin"
  default_root_object = ""

  default_allowed_methods = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]

  # Disable caching for dynamic content (use CachingDisabled policy)
  default_cache_policy_id = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"  # CachingDisabled

  aliases         = ["www.example.com"]
  certificate_arn = module.cert_us_east_1.certificate_arn
  price_class     = "PriceClass_All"

  tags = { Environment = "production" }
}
