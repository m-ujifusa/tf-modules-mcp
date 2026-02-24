########################################
# Estimated Monthly Costs (us-east-1)
########################################
#
# ECR storage:       $0.10/GB/mo
# ECR data transfer: $0.09/GB outbound (within-region to ECS/EKS is free)
#
# Typical usage:
#   Small app (5 images, ~100MB each):   ~$0.05/mo
#   Medium app (50 images, ~200MB each): ~$1.00/mo
#   Large app (200 images, ~500MB each): ~$10.00/mo
#
# Image scanning:
#   Basic scanning:    Free (on-push only)
#   Enhanced scanning: $0.09/image/mo + $0.01/rescan (via Inspector)
#
# Lifecycle policies keep costs predictable by auto-deleting old images.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "ecr-repository"
  })
}

########################################
# ECR Repository
########################################

resource "aws_ecr_repository" "this" {
  name                 = var.name_prefix
  image_tag_mutability = var.image_tag_mutability
  force_delete         = var.force_delete

  image_scanning_configuration {
    scan_on_push = var.scan_on_push
  }

  dynamic "encryption_configuration" {
    for_each = var.encryption_type != "AES256" ? [1] : []

    content {
      encryption_type = var.encryption_type
      kms_key         = var.kms_key_arn
    }
  }

  tags = merge(local.common_tags, {
    Name = var.name_prefix
  })
}

########################################
# Lifecycle Policy
########################################
# Auto-deletes old images to control storage costs.
# Rules are evaluated by priority (lower number = higher priority).

resource "aws_ecr_lifecycle_policy" "this" {
  count = var.lifecycle_policy != null ? 1 : 0

  repository = aws_ecr_repository.this.name
  policy     = var.lifecycle_policy
}

# Default lifecycle policy: keep last N tagged images, expire untagged after 1 day
resource "aws_ecr_lifecycle_policy" "default" {
  count = var.lifecycle_policy == null ? 1 : 0

  repository = aws_ecr_repository.this.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images after ${var.untagged_image_expiry_days} days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_image_expiry_days
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Keep last ${var.max_tagged_image_count} tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = var.lifecycle_tag_prefixes
          countType     = "imageCountMoreThan"
          countNumber   = var.max_tagged_image_count
        }
        action = {
          type = "expire"
        }
      },
    ]
  })
}

########################################
# Repository Policy (optional)
########################################
# Controls who can push/pull images. Common use cases:
# - Cross-account pull access
# - CI/CD service access
# - Organization-wide read access

resource "aws_ecr_repository_policy" "this" {
  count = var.repository_policy != null ? 1 : 0

  repository = aws_ecr_repository.this.name
  policy     = var.repository_policy
}

# Cross-account pull access (convenience shortcut)
resource "aws_ecr_repository_policy" "cross_account" {
  count = var.repository_policy == null && length(var.cross_account_pull_arns) > 0 ? 1 : 0

  repository = aws_ecr_repository.this.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "CrossAccountPull"
      Effect = "Allow"
      Principal = {
        AWS = var.cross_account_pull_arns
      }
      Action = [
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage",
        "ecr:BatchCheckLayerAvailability",
      ]
    }]
  })
}
