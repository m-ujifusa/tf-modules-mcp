########################################
# IAM Role -- Example Configurations
########################################

########################################
# Lambda Execution Role
########################################

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

module "lambda_role" {
  source = "../"

  name_prefix        = "myapp-lambda"
  description        = "Lambda execution role for myapp functions"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json

  managed_policy_arns = [
    "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole",
  ]

  inline_policies = [
    {
      name = "secrets-access"
      policy = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Effect   = "Allow"
          Action   = ["secretsmanager:GetSecretValue"]
          Resource = "arn:aws:secretsmanager:us-east-1:*:secret:myapp/*"
        }]
      })
    }
  ]

  tags = { Environment = "production" }
}

########################################
# EC2 Instance Role (with instance profile)
########################################

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

module "ec2_role" {
  source = "../"

  name_prefix        = "myapp-ec2"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json

  managed_policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",  # SSM Session Manager
    "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy",
  ]

  create_instance_profile = true  # Required for EC2 attach

  tags = { Environment = "production" }
}

########################################
# EKS IRSA Role (Kubernetes service account)
########################################

data "aws_iam_openid_connect_provider" "eks" {
  url = module.eks.cluster_oidc_issuer_url
}

data "aws_iam_policy_document" "irsa_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.eks.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${replace(data.aws_iam_openid_connect_provider.eks.url, "https://", "")}:sub"
      values   = ["system:serviceaccount:myapp:myapp-sa"]
    }
  }
}

module "irsa_role" {
  source = "../"

  name_prefix        = "myapp-irsa"
  assume_role_policy = data.aws_iam_policy_document.irsa_assume.json

  inline_policies = [
    {
      name = "s3-access"
      policy = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Effect   = "Allow"
          Action   = ["s3:GetObject", "s3:PutObject"]
          Resource = "arn:aws:s3:::myapp-data/*"
        }]
      })
    }
  ]

  tags = { Environment = "production" }
}
