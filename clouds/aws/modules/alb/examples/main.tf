########################################
# ALB -- Example Configurations
########################################
#
# | Configuration               | Cost/mo | Use case                      |
# |-----------------------------|---------|-------------------------------|
# | Public HTTPS + redirect     | ~$20    | Internet-facing web app       |
# | Internal, HTTP only         | ~$20    | Internal microservices        |
# | Multi-service path routing  | ~$25    | API gateway pattern           |
#

########################################
# Public HTTPS ALB -- Single service
########################################

module "alb" {
  source = "../"

  name_prefix        = "myapp-prod"
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.public_subnet_ids
  security_group_ids = [module.sg_alb.security_group_id]

  certificate_arn = module.cert.certificate_arn

  target_groups = [
    {
      name              = "api"
      port              = 8080
      target_type       = "ip"
      health_check_path = "/health"
    }
  ]

  default_target_group = "api"

  tags = { Environment = "production" }
}

# Route 53 alias record
resource "aws_route53_record" "app" {
  zone_id = module.dns.public_zone_id
  name    = "api.example.com"
  type    = "A"

  alias {
    name                   = module.alb.alb_dns_name
    zone_id                = module.alb.alb_zone_id
    evaluate_target_health = true
  }
}

########################################
# Multi-service -- Path-based routing
########################################

module "alb_multi" {
  source = "../"

  name_prefix        = "myapp-prod"
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.public_subnet_ids
  security_group_ids = [module.sg_alb.security_group_id]

  certificate_arn = module.cert.certificate_arn

  target_groups = [
    {
      name              = "api"
      port              = 8080
      target_type       = "ip"
      health_check_path = "/api/health"
    },
    {
      name              = "admin"
      port              = 9090
      target_type       = "ip"
      health_check_path = "/admin/health"
    },
    {
      name              = "default"
      port              = 3000
      target_type       = "ip"
      health_check_path = "/health"
    }
  ]

  default_target_group = "default"

  listener_rules = [
    {
      priority      = 10
      target_group  = "api"
      path_patterns = ["/api/*"]
    },
    {
      priority      = 20
      target_group  = "admin"
      path_patterns = ["/admin/*"]
    }
  ]

  tags = { Environment = "production" }
}
