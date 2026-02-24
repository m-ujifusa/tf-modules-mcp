########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# EKS control plane:  $0.10/hr = ~$73/mo (fixed, unavoidable)
#
# KMS key (secrets encryption):  ~$1/mo + $0.03 per 10k API calls
#   With encryption:   ~$74/mo
#   Without encryption: ~$73/mo
#
# Control plane logging (CloudWatch):
#   Ingestion: ~$0.50/GB
#   Storage: ~$0.03/GB/mo
#   Minimal cluster (dev):      $5-15/mo
#   Active cluster (prod):      $20-80/mo depending on log types enabled
#   All 5 log types, busy cluster: $100+/mo
#
# Total control plane only (no nodes):
#   Dev (no encryption, minimal logs):  ~$78-88/mo
#   Prod (encryption, all logs):        ~$95-175/mo
#
# Note: Node costs (EC2/Fargate) are separate -- see eks-node-group module.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "eks-cluster"
  })

  create_kms_key = var.enable_secrets_encryption && var.kms_key_arn == null
  kms_key_arn    = local.create_kms_key ? aws_kms_key.eks[0].arn : var.kms_key_arn
}

########################################
# IAM Role -- EKS Cluster
########################################

resource "aws_iam_role" "cluster" {
  name = "${var.name_prefix}-eks-cluster"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "eks.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "cluster_policy" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy_attachment" "vpc_resource_controller" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
}

########################################
# KMS Key -- Secrets Encryption
########################################

resource "aws_kms_key" "eks" {
  count = local.create_kms_key ? 1 : 0

  description             = "EKS secrets encryption for ${var.name_prefix}"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-eks"
  })
}

resource "aws_kms_alias" "eks" {
  count = local.create_kms_key ? 1 : 0

  name          = "alias/${var.name_prefix}-eks"
  target_key_id = aws_kms_key.eks[0].key_id
}

########################################
# Security Group -- Cluster
########################################
# EKS creates a managed "cluster security group" automatically and attaches
# it to both the control plane ENIs and node ENIs. This additional SG is for
# any custom rules you need beyond the managed defaults.

resource "aws_security_group" "cluster" {
  name        = "${var.name_prefix}-eks-cluster"
  description = "Additional security group for ${var.name_prefix} EKS cluster control plane"
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-eks-cluster"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "cluster_egress" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.cluster.id
  description       = "Allow all outbound traffic"
}

########################################
# CloudWatch Log Group
########################################
# Created before the cluster so logs have somewhere to go immediately.

resource "aws_cloudwatch_log_group" "cluster" {
  name              = "/aws/eks/${var.name_prefix}/cluster"
  retention_in_days = var.log_retention_days

  tags = local.common_tags
}

########################################
# EKS Cluster
########################################

resource "aws_eks_cluster" "this" {
  name     = var.name_prefix
  version  = var.cluster_version
  role_arn = aws_iam_role.cluster.arn

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_public_access  = var.endpoint_public_access
    endpoint_private_access = var.endpoint_private_access
    public_access_cidrs     = var.endpoint_public_access ? var.public_access_cidrs : null
    security_group_ids      = [aws_security_group.cluster.id]
  }

  access_config {
    authentication_mode = var.authentication_mode
  }

  enabled_cluster_log_types = var.enabled_log_types

  dynamic "encryption_config" {
    for_each = var.enable_secrets_encryption ? [1] : []

    content {
      provider {
        key_arn = local.kms_key_arn
      }
      resources = ["secrets"]
    }
  }

  tags = merge(local.common_tags, {
    Name = var.name_prefix
  })

  depends_on = [
    aws_iam_role_policy_attachment.cluster_policy,
    aws_iam_role_policy_attachment.vpc_resource_controller,
    aws_cloudwatch_log_group.cluster,
  ]
}

########################################
# EKS Addons
########################################

resource "aws_eks_addon" "this" {
  for_each = var.cluster_addons

  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.key
  addon_version               = each.value.addon_version
  resolve_conflicts_on_update = each.value.resolve_conflicts_on_update

  tags = local.common_tags
}

########################################
# OIDC Provider -- Required for IRSA
########################################
# Enables IAM Roles for Service Accounts (IRSA), letting Kubernetes
# pods assume IAM roles via annotated service accounts.

data "tls_certificate" "cluster" {
  url = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "cluster" {
  url = aws_eks_cluster.this.identity[0].oidc[0].issuer

  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.cluster.certificates[0].sha1_fingerprint]

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-eks-oidc"
  })
}

########################################
# Access Entries
########################################

resource "aws_eks_access_entry" "this" {
  for_each = var.access_entries

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value.principal_arn
  type          = each.value.type

  tags = local.common_tags
}

resource "aws_eks_access_policy_association" "this" {
  for_each = merge([
    for entry_key, entry in var.access_entries : {
      for policy_key, policy in entry.policy_associations :
      "${entry_key}:${policy_key}" => {
        principal_arn = entry.principal_arn
        policy_arn    = policy.policy_arn
        access_scope  = policy.access_scope
      }
    }
  ]...)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value.principal_arn
  policy_arn    = each.value.policy_arn

  access_scope {
    type       = each.value.access_scope.type
    namespaces = each.value.access_scope.namespaces
  }

  depends_on = [aws_eks_access_entry.this]
}
