########################################
# RDS PostgreSQL -- Example Configurations
########################################
#
# | Configuration                    | Cost/mo   | Use case              |
# |----------------------------------|-----------|-----------------------|
# | db.t3.micro, Single-AZ, 20GB     | ~$13      | Dev/test              |
# | db.t3.medium, Single-AZ, 100GB   | ~$65      | Staging               |
# | db.t3.medium, Multi-AZ, 100GB    | ~$118     | Production (small)    |
# | db.r6g.large, Multi-AZ, 500GB    | ~$408     | Production (large)    |
#

########################################
# Dev -- Small single-AZ instance
########################################

module "postgres_dev" {
  source = "../"

  name_prefix        = "myapp-dev"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_db.security_group_id]

  engine_version = "16.3"
  instance_class = "db.t3.micro"

  master_password = var.db_password

  multi_az              = false
  deletion_protection   = false
  skip_final_snapshot   = true
  backup_retention_days = 1

  tags = { Environment = "dev" }
}

########################################
# Production -- Multi-AZ with enhanced monitoring
########################################

module "postgres_prod" {
  source = "../"

  name_prefix        = "myapp-prod"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_db.security_group_id]

  engine_version        = "16.3"
  instance_class        = "db.r6g.large"
  allocated_storage     = 100
  max_allocated_storage = 1000

  master_password = var.db_password

  multi_az = true

  backup_retention_days = 14
  deletion_protection   = true
  skip_final_snapshot   = false

  enhanced_monitoring_interval        = 60
  enable_performance_insights         = true
  performance_insights_retention_days = 7

  parameters = [
    { name = "log_min_duration_statement", value = "1000" },  # Log queries > 1s
    { name = "log_connections",            value = "1" },
  ]

  tags = {
    Environment = "production"
    CostCenter  = "platform"
  }
}
