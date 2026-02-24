########################################
# IAM Role Module
########################################
#
# Approximate monthly costs:
#   IAM roles and policies: $0.00 (free)
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "iam-role"
  })
}

########################################
# IAM Role
########################################

resource "aws_iam_role" "this" {
  name                 = "${var.name_prefix}-role"
  description          = var.description
  assume_role_policy   = var.assume_role_policy
  max_session_duration = var.max_session_duration
  path                 = var.path

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-role"
  })
}

########################################
# Managed Policy Attachments
########################################

resource "aws_iam_role_policy_attachment" "managed" {
  for_each = toset(var.managed_policy_arns)

  role       = aws_iam_role.this.name
  policy_arn = each.value
}

########################################
# Inline Policies
########################################

resource "aws_iam_role_policy" "inline" {
  for_each = { for p in var.inline_policies : p.name => p }

  name   = each.key
  role   = aws_iam_role.this.id
  policy = each.value.policy
}

########################################
# Instance Profile (EC2 use)
########################################

resource "aws_iam_instance_profile" "this" {
  count = var.create_instance_profile ? 1 : 0

  name = "${var.name_prefix}-profile"
  role = aws_iam_role.this.name

  tags = local.common_tags
}
