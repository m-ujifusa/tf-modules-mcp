########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# Node costs are dominated by EC2 instances. Total = (instance cost) x (node count).
#
# Example monthly costs for a 2-node group:
#
# | Instance Type | Capacity | Per Node | 2 Nodes | Use Case                    |
# |---------------|----------|----------|---------|-----------------------------|
# | t3.medium     | On-Demand| $30      | $60     | Dev, light workloads        |
# | t3.medium     | Spot     | $9-12    | $18-24  | Dev with cost savings       |
# | m5.large      | On-Demand| $70      | $140    | General purpose production  |
# | m5.large      | Spot     | $21-28   | $42-56  | Fault-tolerant prod workers |
# | m5.xlarge     | On-Demand| $140     | $280    | Medium production           |
# | m5.xlarge     | Spot     | $42-56   | $84-112 | Batch, CI/CD runners        |
#
# EBS storage: ~$0.08/GB/mo (gp3). 20 GB default = $1.60/node/mo.
#
# Cluster Autoscaler / Karpenter will scale between min_size and max_size,
# so actual cost depends on workload demand.
#

locals {
  node_group_full_name = "${var.name_prefix}-${var.node_group_name}"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "eks-node-group"
  })
}

########################################
# IAM Role -- Node Group
########################################

resource "aws_iam_role" "node" {
  name = "${local.node_group_full_name}-node"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

# Required: lets nodes join the cluster and pull ECR images
resource "aws_iam_role_policy_attachment" "worker_node" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

# Required: manages ENIs and IP addresses for pod networking (VPC CNI)
resource "aws_iam_role_policy_attachment" "cni" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

# Required: allows nodes to pull container images from ECR
resource "aws_iam_role_policy_attachment" "ecr_read" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# Optional: allows SSM Session Manager access to nodes (no SSH keys needed)
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

########################################
# Launch Template
########################################
# Using a launch template gives us control over disk size, metadata options,
# and future customization (user data, custom AMI) without recreating the
# node group.

resource "aws_launch_template" "node" {
  name = local.node_group_full_name

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.disk_size_gb
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  # IMDSv2 required -- blocks SSRF attacks against the metadata service.
  # This is an AWS security best practice and required by many compliance frameworks.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # 2 required for containers (pod IRSA)
  }

  # Prevent accidental termination from API calls. Nodes should be
  # managed by the ASG / node group, not terminated individually.
  # Note: this does NOT prevent ASG scale-in.
  tag_specifications {
    resource_type = "instance"

    tags = merge(local.common_tags, {
      Name = local.node_group_full_name
    })
  }

  tag_specifications {
    resource_type = "volume"

    tags = merge(local.common_tags, {
      Name = local.node_group_full_name
    })
  }

  tags = merge(local.common_tags, {
    Name = local.node_group_full_name
  })

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# EKS Managed Node Group
########################################

resource "aws_eks_node_group" "this" {
  cluster_name    = var.cluster_name
  node_group_name = local.node_group_full_name
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.subnet_ids

  ami_type       = var.ami_type
  capacity_type  = var.capacity_type
  instance_types = var.instance_types

  version = var.cluster_version

  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }

  scaling_config {
    desired_size = var.desired_size
    min_size     = var.min_size
    max_size     = var.max_size
  }

  update_config {
    max_unavailable = var.max_unavailable
  }

  labels = var.labels

  dynamic "taint" {
    for_each = var.taints

    content {
      key    = taint.value.key
      value  = taint.value.value
      effect = taint.value.effect
    }
  }

  tags = merge(local.common_tags, {
    Name = local.node_group_full_name
  })

  depends_on = [
    aws_iam_role_policy_attachment.worker_node,
    aws_iam_role_policy_attachment.cni,
    aws_iam_role_policy_attachment.ecr_read,
    aws_iam_role_policy_attachment.ssm,
  ]

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}
