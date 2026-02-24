########################################
# RDS MySQL Module
########################################
#
# Approximate monthly costs (us-east-1):
#   db.t3.micro  Single-AZ:  ~$13/mo
#   db.t3.medium Single-AZ:  ~$53/mo
#   db.t3.medium Multi-AZ:   ~$106/mo
#   db.r6g.large Multi-AZ:   ~$350/mo
#   Storage (gp3): $0.115/GB/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "rds-mysql"
  })

  db_identifier   = "${var.name_prefix}-mysql"
  major_version   = split(".", var.engine_version)[0]
  minor_version   = split(".", var.engine_version)[1]
  family_version  = "${local.major_version}.${local.minor_version}"
}

########################################
# DB Subnet Group
########################################

resource "aws_db_subnet_group" "this" {
  name        = "${var.name_prefix}-mysql-subnet-group"
  description = "Subnet group for ${local.db_identifier}"
  subnet_ids  = var.subnet_ids

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-mysql-subnet-group"
  })
}

########################################
# Parameter Group
########################################

resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-mysql${replace(var.engine_version, ".", "")}"
  family      = "mysql${local.family_version}"
  description = "Parameter group for ${local.db_identifier}"

  dynamic "parameter" {
    for_each = var.parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = lookup(parameter.value, "apply_method", "immediate")
    }
  }

  tags = local.common_tags

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# RDS Instance
########################################

resource "aws_db_instance" "this" {
  identifier = local.db_identifier

  # Engine
  engine         = "mysql"
  engine_version = var.engine_version
  instance_class = var.instance_class

  # Storage
  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = var.storage_type
  storage_encrypted     = true
  kms_key_id            = var.kms_key_arn

  # Credentials
  db_name  = var.database_name
  username = var.master_username
  password = var.master_password

  # Network
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = var.security_group_ids
  publicly_accessible    = false
  port                   = 3306

  # HA
  multi_az             = var.multi_az
  parameter_group_name = aws_db_parameter_group.this.name

  # Backups
  backup_retention_period  = var.backup_retention_days
  backup_window            = var.backup_window
  maintenance_window       = var.maintenance_window
  delete_automated_backups = var.delete_automated_backups
  deletion_protection      = var.deletion_protection
  skip_final_snapshot      = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${local.db_identifier}-final-snapshot"

  # Monitoring
  monitoring_interval          = var.enhanced_monitoring_interval
  monitoring_role_arn          = var.enhanced_monitoring_interval > 0 ? aws_iam_role.rds_monitoring[0].arn : null
  performance_insights_enabled = var.enable_performance_insights
  performance_insights_retention_period = var.enable_performance_insights ? var.performance_insights_retention_days : null
  enabled_cloudwatch_logs_exports = var.cloudwatch_logs_exports

  auto_minor_version_upgrade = var.auto_minor_version_upgrade

  tags = merge(local.common_tags, {
    Name = local.db_identifier
  })
}

########################################
# Enhanced Monitoring Role
########################################

data "aws_iam_policy_document" "rds_monitoring_assume" {
  count = var.enhanced_monitoring_interval > 0 ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["monitoring.rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "rds_monitoring" {
  count = var.enhanced_monitoring_interval > 0 ? 1 : 0

  name               = "${var.name_prefix}-mysql-monitoring"
  assume_role_policy = data.aws_iam_policy_document.rds_monitoring_assume[0].json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  count = var.enhanced_monitoring_interval > 0 ? 1 : 0

  role       = aws_iam_role.rds_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}
