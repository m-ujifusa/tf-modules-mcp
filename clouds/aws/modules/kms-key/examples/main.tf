########################################
# KMS Key -- Example Configurations
########################################
#
# | Configuration                   | Cost/mo  | Use case                            |
# |---------------------------------|----------|-------------------------------------|
# | Single-region, rotation on      | ~$1.00   | General encryption for S3/RDS/EBS   |
# | Multi-region with replica       | ~$2.00   | Cross-region DR / replication       |
# | Custom key policy               | ~$1.00   | Granular cross-account access       |
#

########################################
# General Purpose Encryption Key
########################################

module "app_kms_key" {
  source = "../"

  name_prefix             = "myapp-prod"
  description             = "Encryption key for myapp production resources"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  multi_region            = false

  tags = {
    Environment = "production"
    Purpose     = "encryption"
  }
}

########################################
# Multi-Region Key (Disaster Recovery)
########################################

module "dr_kms_key" {
  source = "../"

  name_prefix             = "myapp-prod-dr"
  description             = "Multi-region encryption key for cross-region replication"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  multi_region            = true
  replica_region          = "us-west-2"

  tags = {
    Environment = "production"
    Purpose     = "dr-encryption"
  }
}

########################################
# Key with Custom Policy (Cross-Account Access)
########################################

module "shared_kms_key" {
  source = "../"

  name_prefix             = "myapp-shared"
  description             = "Shared encryption key with cross-account access"
  deletion_window_in_days = 14
  enable_key_rotation     = true

  key_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::111122223333:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCrossAccountDecrypt"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::444455556666:role/DataConsumer"
        }
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Environment = "production"
    Purpose     = "cross-account-encryption"
  }
}
