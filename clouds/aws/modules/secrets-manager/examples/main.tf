########################################
# Secrets Manager -- Example Configurations
########################################
#
# | Configuration                     | Cost/mo  | Use case                          |
# |-----------------------------------|----------|-----------------------------------|
# | Secret, no value, no rotation     | ~$0.40   | Placeholder for external seeding  |
# | Secret with initial value         | ~$0.40   | DB password, API key storage      |
# | Secret with auto-rotation         | ~$0.60   | RDS/Redshift credential rotation  |
#

########################################
# Database Password (Initial Value)
########################################

module "db_secret" {
  source = "../"

  name_prefix  = "myapp-prod"
  secret_name  = "db-password"
  description  = "RDS PostgreSQL master password for myapp production"
  kms_key_arn  = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"

  secret_value            = jsonencode({ username = "admin", password = "changeme123!" })
  recovery_window_in_days = 30

  tags = {
    Environment = "production"
    Service     = "database"
  }
}

########################################
# API Key with Cross-Account Resource Policy
########################################

module "api_key_secret" {
  source = "../"

  name_prefix  = "myapp-prod"
  secret_name  = "third-party-api-key"
  description  = "API key for third-party payment service"

  recovery_window_in_days = 7

  secret_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowLambdaAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::111122223333:role/myapp-prod-lambda-role"
        }
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = "*"
      }
    ]
  })

  tags = {
    Environment = "production"
    Service     = "payments"
  }
}

########################################
# RDS Secret with Automatic Rotation
########################################

module "rds_rotated_secret" {
  source = "../"

  name_prefix  = "myapp-prod"
  secret_name  = "rds-master"
  description  = "Auto-rotating RDS master credentials"
  kms_key_arn  = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"

  secret_value            = jsonencode({ username = "admin", password = "initial-password" })
  recovery_window_in_days = 30

  rotation_lambda_arn = "arn:aws:lambda:us-east-1:111122223333:function:SecretsManagerRDSRotation"
  rotation_days       = 30

  tags = {
    Environment = "production"
    Service     = "database"
    Rotation    = "enabled"
  }
}
