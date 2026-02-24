########################################
# AWS Backup -- Example Configurations
########################################
#
# | Configuration                                  | Cost/mo (100GB) | Use case                            |
# |------------------------------------------------|-----------------|-------------------------------------|
# | Daily backup, 30-day retention, tag-based      | ~$5             | Standard workload protection        |
# | Daily + weekly backups, 90-day retention       | ~$10            | Compliance/audit requirements       |
# | Daily backup + vault lock (WORM), 7-year hold  | ~$5 + compliance| Regulatory compliance (HIPAA, SOC2) |
#

########################################
# Standard Daily Backup (Tag-Based)
########################################

module "standard_backup" {
  source = "../"

  name_prefix = "myapp-prod"
  kms_key_arn = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"

  backup_rules = [
    {
      name                      = "daily-backup"
      schedule                  = "cron(0 5 ? * * *)"
      start_window_minutes      = 60
      completion_window_minutes = 120
      delete_after_days         = 30
    }
  ]

  # Select all resources tagged with Backup=true
  resource_tags = [
    {
      type  = "STRINGEQUALS"
      key   = "Backup"
      value = "true"
    }
  ]

  tags = {
    Environment = "production"
    Service     = "backup"
  }
}

########################################
# Multi-Schedule Backup (Daily + Weekly)
########################################

module "tiered_backup" {
  source = "../"

  name_prefix = "myapp-prod-tiered"

  backup_rules = [
    {
      name                      = "daily-hot"
      schedule                  = "cron(0 5 ? * * *)"
      start_window_minutes      = 60
      completion_window_minutes = 180
      delete_after_days         = 14
    },
    {
      name                      = "weekly-archive"
      schedule                  = "cron(0 5 ? * SUN *)"
      start_window_minutes      = 60
      completion_window_minutes = 480
      delete_after_days         = 90
      cold_storage_after_days   = 30
    }
  ]

  resource_arns = [
    "arn:aws:rds:us-east-1:111122223333:db:myapp-prod-db",
    "arn:aws:dynamodb:us-east-1:111122223333:table/myapp-prod-events",
    "arn:aws:elasticfilesystem:us-east-1:111122223333:file-system/fs-abc123"
  ]

  tags = {
    Environment = "production"
    Service     = "tiered-backup"
  }
}

########################################
# Compliance Backup (Vault Lock / WORM)
########################################

module "compliance_backup" {
  source = "../"

  name_prefix = "myapp-compliance"
  kms_key_arn = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"

  backup_rules = [
    {
      name                      = "daily-compliance"
      schedule                  = "cron(0 3 ? * * *)"
      start_window_minutes      = 60
      completion_window_minutes = 240
      delete_after_days         = 2555 # 7 years
    }
  ]

  # WARNING: vault_lock_min_retention_days cannot be removed once set
  vault_lock_min_retention_days = 2555

  resource_tags = [
    {
      type  = "STRINGEQUALS"
      key   = "DataClass"
      value = "regulated"
    }
  ]

  tags = {
    Environment = "production"
    Compliance  = "hipaa-sox"
  }
}
