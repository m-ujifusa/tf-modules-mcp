########################################
# ACM Certificate -- Example Configurations
########################################
#
# | Configuration                         | Cost/mo | Use case                  |
# |---------------------------------------|---------|---------------------------|
# | Public cert, DNS validation (auto)    | $0      | ALB / CloudFront / APIGW  |
# | Wildcard cert                         | $0      | Cover all subdomains       |
# | Multi-SAN cert                        | $0      | Multiple domains on 1 cert |
#

########################################
# Standard -- Single domain, auto DNS validation
########################################

module "cert" {
  source = "../"

  name_prefix   = "myapp-prod"
  domain_name   = "example.com"
  route53_zone_id = module.dns.public_zone_id

  tags = {
    Environment = "production"
  }
}

########################################
# Wildcard -- Covers all subdomains
########################################

module "cert_wildcard" {
  source = "../"

  name_prefix = "myapp-wildcard"
  domain_name = "*.example.com"

  subject_alternative_names = ["example.com"]  # Include apex alongside wildcard

  route53_zone_id = module.dns.public_zone_id

  tags = {
    Environment = "production"
  }
}

########################################
# Multi-SAN -- Multiple services on one cert
########################################

module "cert_multi" {
  source = "../"

  name_prefix = "myapp-services"
  domain_name = "api.example.com"

  subject_alternative_names = [
    "app.example.com",
    "admin.example.com",
    "static.example.com",
  ]

  route53_zone_id = module.dns.public_zone_id

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}

# Use with ALB:
# resource "aws_lb_listener" "https" {
#   certificate_arn = module.cert.certificate_arn
#   ...
# }
