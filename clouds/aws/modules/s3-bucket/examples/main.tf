########################################
# S3 Bucket -- Example Configurations
########################################
#
# | Configuration                     | Cost/mo (100GB) | Use case                   |
# |-----------------------------------|-----------------|----------------------------|
# | Standard, versioned               | ~$2.30          | General purpose data store |
# | Standard-IA transition (90 days)  | ~$1.50          | Infrequently accessed data |
# | Expiration (logs, 30 days)        | ~$0.69          | Access/audit logs          |
#

########################################
# Application Data Bucket
########################################

module "data_bucket" {
  source = "../"

  name_prefix   = "myapp-prod"
  bucket_suffix = "data"

  enable_versioning   = true
  block_public_access = true

  lifecycle_rules = [
    {
      id              = "transition-old-versions"
      transition_days = 90
      transition_storage_class = "STANDARD_IA"
      noncurrent_version_expiration_days = 365
    }
  ]

  tags = {
    Environment = "production"
    DataClass   = "internal"
  }
}

########################################
# Static Assets / SPA Hosting
########################################

module "assets_bucket" {
  source = "../"

  name_prefix   = "myapp-prod"
  bucket_suffix = "assets"

  enable_versioning   = false
  block_public_access = false  # Required for static hosting

  cors_rules = [
    {
      allowed_methods = ["GET", "HEAD"]
      allowed_origins = ["https://app.example.com"]
      max_age_seconds = 86400
    }
  ]

  tags = { Environment = "production" }
}

########################################
# Log Archive Bucket
########################################

module "logs_bucket" {
  source = "../"

  name_prefix   = "myapp-prod"
  bucket_suffix = "logs"

  enable_versioning   = false
  block_public_access = true

  lifecycle_rules = [
    {
      id              = "expire-logs"
      expiration_days = 90
    }
  ]

  tags = {
    Environment = "production"
    Purpose     = "access-logs"
  }
}
