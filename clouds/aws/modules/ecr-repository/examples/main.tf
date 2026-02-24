########################################
# ECR Repository Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (us-east-1):
#
# | Configuration          | Images Stored | Storage  | Scanning | Total     |
# |------------------------|---------------|----------|----------|-----------|
# | Dev (few images)       | ~5 x 100MB    | ~$0.05   | Free     | ~$0.05/mo |
# | Prod (lifecycle kept)  | ~30 x 200MB   | ~$0.60   | Free     | ~$0.60/mo |
# | Multi-arch, many tags  | ~100 x 500MB  | ~$5.00   | Free     | ~$5.00/mo |
#
# Within-region pulls (ECS, EKS, Lambda) are free. Outbound to internet: $0.09/GB.
#

########################################
# Dev -- ~$0.05/mo
########################################
# Mutable tags (allows re-pushing 'latest'), scan on push, aggressive cleanup.
# Good for: development, CI/CD iteration, personal projects.

module "ecr_dev" {
  source = "../"

  name_prefix          = "myapp-dev"
  image_tag_mutability = "MUTABLE"
  scan_on_push         = true
  force_delete         = true

  max_tagged_image_count     = 10
  untagged_image_expiry_days = 1

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- ~$0.60/mo
########################################
# Immutable tags (prevents overwriting releases), scan on push,
# retain last 30 tagged images.
# Good for: production workloads, auditable deployments.

module "ecr_prod" {
  source = "../"

  name_prefix          = "myapp-api"
  image_tag_mutability = "IMMUTABLE"
  scan_on_push         = true
  force_delete         = false

  max_tagged_image_count     = 30
  untagged_image_expiry_days = 1

  tags = {
    Environment = "production"
    Service     = "api"
  }
}

########################################
# Cross-Account -- ~$0.60/mo + transfer
########################################
# Production repo with pull access for staging and dev accounts.
# Good for: multi-account AWS organizations.

module "ecr_shared" {
  source = "../"

  name_prefix          = "platform/shared-base"
  image_tag_mutability = "IMMUTABLE"
  scan_on_push         = true

  cross_account_pull_arns = [
    "arn:aws:iam::111111111111:root", # staging account
    "arn:aws:iam::222222222222:root", # dev account
  ]

  max_tagged_image_count = 50

  tags = {
    Environment = "production"
    Scope       = "shared"
  }
}

########################################
# KMS Encrypted -- ~$1.60/mo
########################################
# Customer-managed KMS encryption for regulated environments.
# Good for: compliance, HIPAA, FedRAMP.

module "ecr_encrypted" {
  source = "../"

  name_prefix     = "myapp-secure"
  encryption_type = "KMS"
  kms_key_arn     = "arn:aws:kms:us-east-1:123456789012:key/12345678-abcd-1234-abcd-123456789012"

  image_tag_mutability = "IMMUTABLE"
  scan_on_push         = true

  tags = {
    Environment = "production"
    Compliance  = "hipaa"
  }
}
