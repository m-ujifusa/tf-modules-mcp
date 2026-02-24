########################################
# AWS Backup Module
########################################
#
# Approximate monthly costs:
#   Backup storage (EBS snapshots):  $0.05/GB/month
#   Backup storage (EFS):            $0.05/GB/month
#   Backup storage (RDS snapshots):  $0.095/GB/month
#   Backup storage (DynamoDB):       $0.10/GB/month
#   Cross-region copy:               $0.02/GB/month + destination storage
#   Vault lock (WORM):               No additional cost
#
#   Typical cost:
#     100GB mixed workload:          ~$7/month
#     1TB with cross-region copy:    ~$90/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "backup"
  })
}

########################################
# Backup Vault
########################################

resource "aws_backup_vault" "this" {
  name        = "${var.name_prefix}-backup-vault"
  kms_key_arn = var.kms_key_arn

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-backup-vault"
  })
}

########################################
# Vault Lock (WORM)
########################################

resource "aws_backup_vault_lock_configuration" "this" {
  count = var.vault_lock_min_retention_days != null ? 1 : 0

  backup_vault_name   = aws_backup_vault.this.name
  min_retention_days  = var.vault_lock_min_retention_days
}

########################################
# IAM Role for Backup
########################################

resource "aws_iam_role" "backup" {
  name = "${var.name_prefix}-backup-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "backup.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-backup-role"
  })
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_role_policy_attachment" "restore" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores"
}

########################################
# Backup Plan
########################################

resource "aws_backup_plan" "this" {
  name = "${var.name_prefix}-backup-plan"

  dynamic "rule" {
    for_each = { for rule in var.backup_rules : rule.name => rule }
    content {
      rule_name         = rule.value.name
      target_vault_name = aws_backup_vault.this.name
      schedule          = rule.value.schedule

      start_window_minutes      = lookup(rule.value, "start_window_minutes", 60)
      completion_window_minutes = lookup(rule.value, "completion_window_minutes", 120)

      lifecycle {
        delete_after       = lookup(rule.value, "delete_after_days", 30)
        cold_storage_after = lookup(rule.value, "cold_storage_after_days", null)
      }
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-backup-plan"
  })
}

########################################
# Backup Selection
########################################

resource "aws_backup_selection" "this" {
  name         = "${var.name_prefix}-backup-selection"
  iam_role_arn = aws_iam_role.backup.arn
  plan_id      = aws_backup_plan.this.id

  resources = var.resource_arns

  dynamic "selection_tag" {
    for_each = var.resource_tags
    content {
      type  = selection_tag.value.type
      key   = selection_tag.value.key
      value = selection_tag.value.value
    }
  }
}
