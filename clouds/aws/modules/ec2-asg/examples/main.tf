########################################
# EC2 ASG Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1):
#
# | Config              | Instance    | Strategy  | Count | Cost/mo  | Use Case                       |
# |---------------------|-------------|-----------|-------|----------|--------------------------------|
# | Bastion             | t3.micro    | On-Demand | 1     | ~$9      | SSH/SSM jump box               |
# | Dev web app         | t3.medium   | On-Demand | 2     | ~$62     | Staging, small web apps        |
# | Prod web app        | m5.large    | On-Demand | 3     | ~$214    | Standard production workloads  |
# | Prod mixed          | m5.large    | Mixed     | 3     | ~$128    | 1 on-demand + 2 spot           |
# | Batch workers       | c5.xlarge   | Spot      | 2-10  | ~$74-370 | CPU-heavy jobs, fault-tolerant |
#
# EBS: ~$1.60/instance (20 GB gp3). ASG/scaling policies: Free.
#

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

########################################
# Bastion Host -- ~$9/mo
########################################
# Minimal instance in a public subnet for SSH/SSM access.
# Single instance is fine -- if it dies the ASG replaces it.
# Prefer SSM Session Manager over SSH (no key_name needed).

module "bastion" {
  source = "../"

  name_prefix = "myapp-prod"
  asg_name    = "bastion"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.public_subnet_ids

  ami_id        = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.micro"

  root_volume_size_gb = 8

  desired_capacity = 1
  min_size         = 1
  max_size         = 1

  health_check_type      = "EC2"
  enable_target_tracking = false

  ingress_rules = [{
    description = "SSH from office"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["203.0.113.0/24"] # Replace with your IP
  }]

  tags = {
    Environment = "production"
    Role        = "bastion"
  }
}

########################################
# Web App (On-Demand) -- ~$62/mo (2x t3.medium)
########################################
# Standard web application behind an ALB. On-demand for
# predictable availability. ELB health checks ensure only
# healthy instances serve traffic.

module "web_on_demand" {
  source = "../"

  name_prefix = "myapp-staging"
  asg_name    = "web"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  ami_id        = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.medium"
  user_data     = filebase64("scripts/web-init.sh")

  root_volume_size_gb = 30

  capacity_strategy = "on-demand"
  desired_capacity  = 2
  min_size          = 2
  max_size          = 4

  health_check_type         = "ELB"
  health_check_grace_period = 300

  target_group_arns      = [module.alb.target_group_arn]
  target_cpu_utilization = 65

  ingress_rules = [{
    description              = "HTTP from ALB"
    from_port                = 8080
    to_port                  = 8080
    protocol                 = "tcp"
    source_security_group_id = module.alb.security_group_id
  }]

  tags = {
    Environment = "staging"
    Role        = "web"
  }
}

########################################
# Production Mixed -- ~$128/mo (1 on-demand + 2 spot)
########################################
# Cost-optimized production: on-demand base for stability,
# spot instances for overflow. Multiple instance types
# improve spot availability.

module "web_mixed" {
  source = "../"

  name_prefix = "myapp-prod"
  asg_name    = "web"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  ami_id        = data.aws_ssm_parameter.al2023.value
  instance_type = "m5.large"
  user_data     = filebase64("scripts/web-init.sh")

  root_volume_size_gb = 50

  capacity_strategy               = "mixed"
  mixed_instances_override        = ["m5.large", "m5a.large", "m5d.large", "m4.large"]
  on_demand_base_capacity         = 1
  on_demand_percentage_above_base = 0

  desired_capacity = 3
  min_size         = 2
  max_size         = 8

  health_check_type         = "ELB"
  health_check_grace_period = 300

  target_group_arns      = [module.alb.target_group_arn]
  target_cpu_utilization = 60

  ingress_rules = [{
    description              = "HTTP from ALB"
    from_port                = 8080
    to_port                  = 8080
    protocol                 = "tcp"
    source_security_group_id = module.alb.security_group_id
  }]

  tags = {
    Environment = "production"
    Role        = "web"
  }
}

########################################
# Spot Workers -- ~$74-370/mo (2-10x c5.xlarge spot)
########################################
# Fully spot-backed worker pool for batch processing,
# background jobs, or CI runners. Can scale to zero when idle.
# Multiple instance types for maximum spot availability.

module "workers_spot" {
  source = "../"

  name_prefix = "myapp-prod"
  asg_name    = "worker"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  ami_id        = data.aws_ssm_parameter.al2023.value
  instance_type = "c5.xlarge"
  user_data     = filebase64("scripts/worker-init.sh")

  root_volume_size_gb = 50

  capacity_strategy        = "spot"
  mixed_instances_override = ["c5.xlarge", "c5a.xlarge", "c5d.xlarge", "m5.xlarge"]

  desired_capacity = 2
  min_size         = 0
  max_size         = 10

  health_check_type      = "EC2"
  target_cpu_utilization = 70

  instance_policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSQSFullAccess",
  ]

  tags = {
    Environment = "production"
    Role        = "worker"
  }
}
