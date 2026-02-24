########################################
# CloudTrail -- Example Configurations
########################################
#
# | Configuration                                     | Cost/mo  | Use case                              |
# |---------------------------------------------------|----------|---------------------------------------|
# | Multi-region, management events only              | ~$0-2    | Baseline compliance (free first trail)|
# | Multi-region + S3 data events + CW Logs           | ~$15     | Full audit trail with alerting        |
# | Multi-region + Insights + KMS + CW Logs           | ~$25     | Security-focused compliance           |
#

########################################
# Baseline Multi-Region Trail
########################################

module "baseline_trail" {
  source = "../"

  name_prefix    = "myapp-prod"
  s3_bucket_name = "myapp-prod-cloudtrail-logs"
  multi_region   = true

  tags = {
    Environment = "production"
    Purpose     = "audit"
  }
}

########################################
# Full Audit Trail (S3 + Lambda Data Events)
########################################

module "full_audit_trail" {
  source = "../"

  name_prefix    = "myapp-prod-audit"
  s3_bucket_name = "myapp-prod-cloudtrail-logs"
  multi_region   = true
  kms_key_arn    = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"
  log_group_arn  = "arn:aws:logs:us-east-1:111122223333:log-group:/aws/cloudtrail/myapp-prod"

  event_selectors = [
    {
      read_write_type           = "All"
      include_management_events = true
      data_resources = [
        {
          type   = "AWS::S3::Object"
          values = ["arn:aws:s3:::myapp-prod-data/"]
        },
        {
          type   = "AWS::Lambda::Function"
          values = ["arn:aws:lambda"]
        }
      ]
    }
  ]

  tags = {
    Environment = "production"
    Purpose     = "full-audit"
    Compliance  = "soc2"
  }
}

########################################
# Security-Focused Trail (Insights + Encryption)
########################################

module "security_trail" {
  source = "../"

  name_prefix    = "myapp-prod-sec"
  s3_bucket_name = "myapp-prod-cloudtrail-logs"
  multi_region   = true
  kms_key_arn    = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"
  log_group_arn  = "arn:aws:logs:us-east-1:111122223333:log-group:/aws/cloudtrail/myapp-security"
  enable_insight = true

  event_selectors = [
    {
      read_write_type           = "WriteOnly"
      include_management_events = true
    }
  ]

  tags = {
    Environment = "production"
    Purpose     = "security-monitoring"
    Compliance  = "hipaa-pci"
  }
}
