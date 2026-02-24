########################################
# EKS IRSA / Pod Identity Module -- Example Configurations
########################################
#
# Costs: $0/mo for either IRSA or Pod Identity. You only pay for the
# AWS services the role grants access to.
#
# Two identity modes are available:
#
# | Mode         | Setup complexity | Service account annotation | Addon required           |
# |--------------|------------------|---------------------------|--------------------------|
# | IRSA         | Medium           | Yes (role ARN annotation) | No (uses OIDC provider)  |
# | Pod Identity | Low              | No                        | Yes (eks-pod-identity-agent) |
#

########################################
# IRSA -- AWS Load Balancer Controller
########################################
# Manages ALBs/NLBs for Kubernetes Ingress and Service resources.
# Uses IRSA because most Helm charts expect the annotation-based approach.

module "irsa_lb_controller" {
  source = "../"

  name_prefix      = "myapp-prod"
  role_name_suffix = "aws-lb-controller"

  use_pod_identity = false

  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url

  service_account_namespace = "kube-system"
  service_account_name      = "aws-load-balancer-controller"

  policy_arns = [aws_iam_policy.lb_controller.arn]

  tags = {
    Environment = "production"
  }
}

########################################
# IRSA -- External DNS
########################################
# Manages Route53 records from Kubernetes Ingress/Service annotations.

module "irsa_external_dns" {
  source = "../"

  name_prefix      = "myapp-prod"
  role_name_suffix = "external-dns"

  use_pod_identity = false

  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url

  service_account_namespace = "kube-system"
  service_account_name      = "external-dns"

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["route53:ChangeResourceRecordSets"]
        Resource = ["arn:aws:route53:::hostedzone/*"]
      },
      {
        Effect = "Allow"
        Action = [
          "route53:ListHostedZones",
          "route53:ListResourceRecordSets",
          "route53:ListTagsForResource",
        ]
        Resource = ["*"]
      },
    ]
  })

  tags = {
    Environment = "production"
  }
}

########################################
# Pod Identity -- Application Backend
########################################
# Example using Pod Identity for an application service.
# No service account annotation needed -- the association is managed
# by AWS. Simpler for workloads you control directly.
# Requires `eks-pod-identity-agent` addon on the cluster.

module "pod_identity_app_backend" {
  source = "../"

  name_prefix      = "myapp-prod"
  role_name_suffix = "app-backend"

  use_pod_identity = true
  cluster_name     = module.eks.cluster_name

  service_account_namespace = "app"
  service_account_name      = "backend"

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
        ]
        Resource = [
          "arn:aws:s3:::myapp-prod-uploads",
          "arn:aws:s3:::myapp-prod-uploads/*",
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:Query",
          "dynamodb:UpdateItem",
        ]
        Resource = ["arn:aws:dynamodb:us-east-1:123456789012:table/myapp-sessions"]
      },
    ]
  })

  tags = {
    Environment = "production"
  }
}

########################################
# Pod Identity -- Cert Manager
########################################
# Automates TLS certificate issuance via Let's Encrypt with
# Route53 DNS-01 challenge validation. Using Pod Identity for
# a clean, annotation-free setup.

module "pod_identity_cert_manager" {
  source = "../"

  name_prefix      = "myapp-prod"
  role_name_suffix = "cert-manager"

  use_pod_identity = true
  cluster_name     = module.eks.cluster_name

  service_account_namespace = "cert-manager"
  service_account_name      = "cert-manager"

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["route53:GetChange"]
        Resource = ["arn:aws:route53:::change/*"]
      },
      {
        Effect = "Allow"
        Action = [
          "route53:ChangeResourceRecordSets",
          "route53:ListResourceRecordSets",
        ]
        Resource = ["arn:aws:route53:::hostedzone/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["route53:ListHostedZonesByName"]
        Resource = ["*"]
      },
    ]
  })

  tags = {
    Environment = "production"
  }
}
