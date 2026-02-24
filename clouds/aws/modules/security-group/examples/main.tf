########################################
# Security Group -- Example Configurations
########################################

########################################
# ALB Security Group -- Public HTTPS ingress
########################################

module "sg_alb" {
  source = "../"

  name_prefix = "myapp-alb"
  vpc_id      = module.vpc.vpc_id
  description = "ALB: allow HTTP and HTTPS from internet"

  ingress_rules = [
    {
      description = "HTTP from internet"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    },
    {
      description = "HTTPS from internet"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
  ]

  tags = { Environment = "production" }
}

########################################
# App Security Group -- Only from ALB
########################################

module "sg_app" {
  source = "../"

  name_prefix = "myapp-app"
  vpc_id      = module.vpc.vpc_id
  description = "App: allow from ALB SG only"

  ingress_rules = [
    {
      description              = "App port from ALB"
      from_port                = 8080
      to_port                  = 8080
      protocol                 = "tcp"
      source_security_group_id = module.sg_alb.security_group_id
    }
  ]

  tags = { Environment = "production" }
}

########################################
# DB Security Group -- Only from app tier
########################################

module "sg_db" {
  source = "../"

  name_prefix = "myapp-db"
  vpc_id      = module.vpc.vpc_id
  description = "DB: allow Postgres from app tier"

  ingress_rules = [
    {
      description              = "Postgres from app"
      from_port                = 5432
      to_port                  = 5432
      protocol                 = "tcp"
      source_security_group_id = module.sg_app.security_group_id
    }
  ]

  # DB instances typically don't need outbound — restrict to nothing
  egress_rules = []

  tags = { Environment = "production" }
}
