########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# Both IRSA and Pod Identity are free. The components:
#   IAM role: Free
#   OIDC federation (IRSA): Free
#   Pod Identity association: Free
#   STS AssumeRole calls: Free
#
# The only costs come from whatever AWS services the role grants
# access to (S3, DynamoDB, SQS, etc.).
#
# Total: $0/mo for the identity plumbing itself.
#

locals {
  role_name = "${var.name_prefix}-${var.role_name_suffix}"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "eks-irsa"
  })
}

########################################
# IAM Role -- IRSA (OIDC Federation)
########################################
#
# How IRSA works:
#   1. Pod has a Kubernetes service account annotated with this role's ARN
#   2. EKS injects a projected token into the pod (JWT signed by the cluster)
#   3. Pod calls STS AssumeRoleWithWebIdentity with the token
#   4. STS validates the token against the OIDC provider
#   5. If the namespace + service account match the trust policy, STS issues
#      temporary AWS credentials scoped to this role
#
# The trust policy restricts which namespace and service account can
# assume this role. This is the security boundary.

resource "aws_iam_role" "irsa" {
  count = var.use_pod_identity ? 0 : 1

  name = local.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = var.oidc_provider_arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
          "${var.oidc_provider_url}:sub" = "system:serviceaccount:${var.service_account_namespace}:${var.service_account_name}"
        }
      }
    }]
  })

  tags = merge(local.common_tags, {
    Name                  = local.role_name
    "eks/service-account" = "${var.service_account_namespace}/${var.service_account_name}"
    "eks/identity-mode"   = "irsa"
  })
}

########################################
# IAM Role -- Pod Identity
########################################
#
# How Pod Identity works:
#   1. The Pod Identity agent (DaemonSet addon) runs on each node
#   2. An association maps a service account to an IAM role (managed by AWS)
#   3. When a pod starts, the agent intercepts IMDS credential requests
#   4. The agent calls EKS Auth API to get temporary credentials for the
#      associated role
#   5. Credentials are injected into the pod transparently
#
# Simpler than IRSA: no OIDC URLs, no service account annotations needed.
# The association itself is the security boundary.

resource "aws_iam_role" "pod_identity" {
  count = var.use_pod_identity ? 1 : 0

  name = local.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "pods.eks.amazonaws.com"
      }
      Action = [
        "sts:AssumeRole",
        "sts:TagSession",
      ]
    }]
  })

  tags = merge(local.common_tags, {
    Name                  = local.role_name
    "eks/service-account" = "${var.service_account_namespace}/${var.service_account_name}"
    "eks/identity-mode"   = "pod-identity"
  })
}

resource "aws_eks_pod_identity_association" "this" {
  count = var.use_pod_identity ? 1 : 0

  cluster_name    = var.cluster_name
  namespace       = var.service_account_namespace
  service_account = var.service_account_name
  role_arn        = aws_iam_role.pod_identity[0].arn

  tags = local.common_tags
}

########################################
# Resolved Role (used by policy attachments)
########################################

locals {
  role_name_resolved = var.use_pod_identity ? aws_iam_role.pod_identity[0].name : aws_iam_role.irsa[0].name
  role_id_resolved   = var.use_pod_identity ? aws_iam_role.pod_identity[0].id : aws_iam_role.irsa[0].id
}

########################################
# Managed Policy Attachments
########################################

resource "aws_iam_role_policy_attachment" "managed" {
  count = length(var.policy_arns)

  role       = local.role_name_resolved
  policy_arn = var.policy_arns[count.index]
}

########################################
# Inline Policy (optional)
########################################

resource "aws_iam_role_policy" "inline" {
  count = var.inline_policy != null ? 1 : 0

  name   = "${local.role_name}-inline"
  role   = local.role_id_resolved
  policy = var.inline_policy
}
