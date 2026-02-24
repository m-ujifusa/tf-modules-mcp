########################################
# Web App Stack
########################################
#
# Traditional web app wiring: VPC -> EC2 ASG -> ALB pattern
#
# This stack demonstrates how modules compose together for a
# classic web application deployment behind a load balancer.
#
# Estimated Monthly Cost (us-east-1):
#   VPC (2-AZ, single NAT):   ~$36
#   EC2 ASG (2x t3.medium):   ~$62
#   ALB:                       ~$22 (fixed) + usage
#   CloudWatch logs:           ~$5-10
#   -----------------------------------
#   Total:                    ~$125-130/mo (staging)
#
# Production variant (multi-NAT + m5.large mixed):
#   VPC (2-AZ, multi-NAT):    ~$72
#   EC2 ASG (3x m5 mixed):   ~$128
#   ALB:                       ~$22 + usage
#   -----------------------------------
#   Total:                    ~$222-250/mo
#

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

########################################
# Variables
########################################

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (e.g., prod, staging)"
  type        = string
  default     = "staging"
}

variable "name" {
  description = "Project name used as prefix for all resources"
  type        = string
  default     = "webapp"
}

locals {
  name_prefix = "${var.name}-${var.environment}"
  azs         = ["${var.region}a", "${var.region}b"]

  common_tags = {
    Project     = var.name
    Environment = var.environment
    ManagedBy   = "terraform"
    Stack       = "web-app"
  }
}

########################################
# Data Sources
########################################

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

########################################
# Layer 1: VPC
########################################

module "vpc" {
  source = "../../modules/vpc"

  name_prefix = local.name_prefix
  cidr_block  = "10.0.0.0/16"
  azs         = local.azs

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true # Single NAT for staging -- use false for prod

  enable_flow_logs        = true
  flow_log_retention_days = 14

  tags = local.common_tags
}

########################################
# Layer 2: ALB
########################################
# Note: the ALB module is not yet implemented. This shows the pattern
# using native resources. Replace with module "alb" when available.

resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-alb"
  description = "Security group for ${local.name_prefix} ALB"
  vpc_id      = module.vpc.vpc_id # <-- wired from vpc

  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP from internet (redirect to HTTPS)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-alb"
  })
}

resource "aws_lb" "this" {
  name               = local.name_prefix
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = module.vpc.public_subnet_ids # <-- wired from vpc

  tags = local.common_tags
}

resource "aws_lb_target_group" "app" {
  name     = "${local.name_prefix}-app"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = module.vpc.vpc_id # <-- wired from vpc

  health_check {
    path                = "/health"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
  }

  tags = local.common_tags
}

resource "aws_lb_listener" "http" {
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
# Layer 3: EC2 ASG
########################################
# Consumes: vpc.vpc_id, vpc.private_subnet_ids, alb target group

module "app" {
  source = "../../modules/ec2-asg"

  name_prefix = local.name_prefix
  asg_name    = "web"

  vpc_id     = module.vpc.vpc_id             # <-- wired from vpc
  subnet_ids = module.vpc.private_subnet_ids # <-- wired from vpc

  ami_id        = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.medium"

  root_volume_size_gb = 30

  capacity_strategy = "on-demand"
  desired_capacity  = 2
  min_size          = 2
  max_size          = 4

  health_check_type         = "ELB"
  health_check_grace_period = 300

  target_group_arns      = [aws_lb_target_group.app.arn] # <-- wired from ALB
  target_cpu_utilization = 65

  # Allow traffic from ALB only
  ingress_rules = [{
    description              = "HTTP from ALB"
    from_port                = 8080
    to_port                  = 8080
    protocol                 = "tcp"
    source_security_group_id = aws_security_group.alb.id # <-- wired from ALB SG
  }]

  tags = local.common_tags
}

########################################
# Layer 4: Lambda (async worker)
########################################
# Optional: a Lambda function triggered by events, also in the VPC
# to access the same database. Shows Lambda + VPC wiring.

# module "async_worker" {
#   source = "../../modules/lambda-function"
#
#   name_prefix   = local.name_prefix
#   function_name = "async-worker"
#   description   = "Processes background jobs from SQS"
#
#   runtime       = "python3.12"
#   handler       = "worker.handler"
#   architectures = ["arm64"]
#
#   filename         = "dist/async-worker.zip"
#   source_code_hash = filebase64sha256("dist/async-worker.zip")
#
#   memory_size_mb  = 256
#   timeout_seconds = 60
#
#   vpc_config = {
#     subnet_ids         = module.vpc.private_subnet_ids    # <-- wired from vpc
#     security_group_ids = [aws_security_group.lambda.id]
#   }
#
#   tags = local.common_tags
# }

########################################
# Outputs
########################################

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "alb_dns_name" {
  description = "DNS name of the ALB -- point your domain here"
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Route53 zone ID of the ALB -- for alias records"
  value       = aws_lb.this.zone_id
}

output "asg_name" {
  value = module.app.asg_name
}

output "app_security_group_id" {
  value = module.app.security_group_id
}
