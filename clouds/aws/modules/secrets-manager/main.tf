########################################
# Secrets Manager Module
########################################
#
# Approximate monthly costs:
#   Secret storage:               $0.40/secret/month
#   API calls:                    $0.05 per 10,000 calls
#   Rotation (Lambda invocations): ~$0.20/month (at 30-day rotation)
#
#   Typical cost:
#     Single secret, no rotation:  ~$0.40/month
#     Single secret + rotation:    ~$0.60/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "secrets-manager"
  })

  secret_name = "${var.name_prefix}-${var.secret_name}"
}

########################################
# Secret
########################################

resource "aws_secretsmanager_secret" "this" {
  name                    = local.secret_name
  description             = var.description
  kms_key_id              = var.kms_key_arn
  recovery_window_in_days = var.recovery_window_in_days

  tags = merge(local.common_tags, {
    Name = local.secret_name
  })
}

########################################
# Secret Version (initial value)
########################################

resource "aws_secretsmanager_secret_version" "this" {
  count = var.secret_value != null ? 1 : 0

  secret_id     = aws_secretsmanager_secret.this.id
  secret_string = var.secret_value
}

########################################
# Secret Rotation
########################################

resource "aws_secretsmanager_secret_rotation" "this" {
  count = var.rotation_lambda_arn != null ? 1 : 0

  secret_id           = aws_secretsmanager_secret.this.id
  rotation_lambda_arn = var.rotation_lambda_arn

  rotation_rules {
    automatically_after_days = var.rotation_days
  }
}

########################################
# Secret Resource Policy
########################################

resource "aws_secretsmanager_secret_policy" "this" {
  count = var.secret_policy != null ? 1 : 0

  secret_arn = aws_secretsmanager_secret.this.arn
  policy     = var.secret_policy
}
