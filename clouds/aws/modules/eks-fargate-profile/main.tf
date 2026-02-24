########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# Fargate pricing is per-pod based on vCPU and memory requested:
#   vCPU: $0.04048/hr per vCPU (~$29.55/mo)
#   Memory: $0.004445/hr per GB (~$3.24/mo)
#
# Example monthly costs per pod (running 24/7):
#
# | Pod Size (requests)     | vCPU Cost | Memory Cost | Total/pod/mo |
# |-------------------------|-----------|-------------|--------------|
# | 0.25 vCPU / 0.5 GB     | $7.39     | $1.62       | ~$9/mo       |
# | 0.5 vCPU / 1 GB        | $14.78    | $3.24       | ~$18/mo      |
# | 1 vCPU / 2 GB           | $29.55    | $6.49       | ~$36/mo      |
# | 2 vCPU / 4 GB           | $59.10    | $12.98      | ~$72/mo      |
# | 4 vCPU / 8 GB           | $118.21   | $25.95      | ~$144/mo     |
#
# Fargate rounds up to the nearest supported size configuration.
# Minimum charge: 0.25 vCPU + 0.5 GB memory.
#
# Fargate vs EC2 nodes:
#   - Fargate is ~2-3x more expensive per vCPU-hour than equivalent EC2
#   - But: no node management, no idle capacity waste, no patching
#   - Best for: low-traffic services, batch jobs, system pods (coredns),
#     workloads where operational simplicity beats cost optimization
#

locals {
  profile_full_name = "${var.name_prefix}-${var.profile_name}"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "eks-fargate-profile"
  })
}

########################################
# IAM Role -- Fargate Pod Execution
########################################
# This role is assumed by the Fargate infrastructure (kubelet) to pull
# images from ECR, push logs to CloudWatch, and manage ENIs.
# It is NOT the role your application code runs as -- use IRSA for that.

resource "aws_iam_role" "pod_execution" {
  name = "${local.profile_full_name}-fargate"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "eks-fargate-pods.amazonaws.com"
      }
      Condition = {
        ArnLike = {
          "aws:SourceArn" = "arn:aws:eks:*:*:fargateprofile/${var.cluster_name}/*"
        }
      }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "pod_execution" {
  role       = aws_iam_role.pod_execution.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSFargatePodExecutionRolePolicy"
}

########################################
# Fargate Profile
########################################

resource "aws_eks_fargate_profile" "this" {
  fargate_profile_name   = local.profile_full_name
  cluster_name           = var.cluster_name
  pod_execution_role_arn = aws_iam_role.pod_execution.arn
  subnet_ids             = var.subnet_ids

  dynamic "selector" {
    for_each = var.selectors

    content {
      namespace = selector.value.namespace
      labels    = selector.value.labels
    }
  }

  tags = merge(local.common_tags, {
    Name = local.profile_full_name
  })

  depends_on = [aws_iam_role_policy_attachment.pod_execution]
}
