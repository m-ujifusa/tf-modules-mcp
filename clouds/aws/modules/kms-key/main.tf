########################################
# KMS Key Module
########################################
#
# Approximate monthly costs:
#   KMS key (customer managed):  $1.00/key/month
#   Key requests:                $0.03 per 10,000 requests
#   Multi-region replica key:    $1.00/key/month (per replica)
#
#   Typical cost:
#     Single-region key:   ~$1/month
#     Multi-region key:    ~$2/month (primary + 1 replica)
#

data "aws_caller_identity" "current" {}

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "kms-key"
  })

  # Build a default key policy granting root account full access when none provided
  default_key_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccountAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      }
    ]
  })

  key_policy = var.key_policy != null ? var.key_policy : local.default_key_policy
}

########################################
# KMS Key
########################################

resource "aws_kms_key" "this" {
  description             = var.description
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = var.enable_key_rotation
  multi_region            = var.multi_region
  policy                  = local.key_policy

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-key"
  })
}

########################################
# KMS Alias
########################################

resource "aws_kms_alias" "this" {
  name          = "alias/${var.name_prefix}-key"
  target_key_id = aws_kms_key.this.key_id
}

########################################
# Multi-Region Replica Key
########################################

resource "aws_kms_replica_key" "this" {
  count = var.multi_region && var.replica_region != null ? 1 : 0

  description             = "${var.description} (replica in ${var.replica_region})"
  deletion_window_in_days = var.deletion_window_in_days
  primary_key_arn         = aws_kms_key.this.arn
  policy                  = local.key_policy

  provider = aws.replica

  tags = merge(local.common_tags, {
    Name   = "${var.name_prefix}-key-replica"
    Region = var.replica_region
  })
}
