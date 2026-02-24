########################################
# RDS MySQL -- Example Configurations
########################################
#
# | Configuration                    | Cost/mo  | Use case           |
# |----------------------------------|----------|--------------------|
# | db.t3.micro, Single-AZ, 20GB    | ~$13     | Dev/test           |
# | db.t3.medium, Multi-AZ, 100GB   | ~$118    | Production (small) |
#

########################################
# Dev
########################################

module "mysql_dev" {
  source = "../"

  name_prefix        = "myapp-dev"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_db.security_group_id]

  engine_version = "8.0.39"
  instance_class = "db.t3.micro"
  master_password = var.db_password

  multi_az              = false
  deletion_protection   = false
  skip_final_snapshot   = true
  backup_retention_days = 1

  tags = { Environment = "dev" }
}

########################################
# Production -- Multi-AZ with slow query logging
########################################

module "mysql_prod" {
  source = "../"

  name_prefix        = "myapp-prod"
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.sg_db.security_group_id]

  engine_version        = "8.0.39"
  instance_class        = "db.r6g.large"
  allocated_storage     = 100
  max_allocated_storage = 1000

  master_password = var.db_password

  multi_az = true

  backup_retention_days = 14
  deletion_protection   = true
  skip_final_snapshot   = false

  cloudwatch_logs_exports = ["error", "slowquery", "audit"]

  parameters = [
    { name = "slow_query_log",    value = "1" },
    { name = "long_query_time",   value = "1",  apply_method = "immediate" },
    { name = "general_log",       value = "0" },
  ]

  tags = {
    Environment = "production"
    Engine      = "mysql"
  }
}
