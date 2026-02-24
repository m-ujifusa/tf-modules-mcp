# ECR Repository Module

Creates an Amazon ECR repository with image scanning, lifecycle policies for automatic cleanup, encryption, and optional cross-account pull access. Lifecycle policies auto-delete old images to control storage costs.

## Cost Summary

- **Storage**: $0.10/GB/mo. Typical app with lifecycle policies: $0.05-$5.00/mo
- **Data transfer**: Free within-region to ECS/EKS/Lambda. $0.09/GB outbound
- **Basic scanning**: Free (on-push)
- **Enhanced scanning (Inspector)**: $0.09/image/mo + $0.01/rescan

## Usage Example

```hcl
module "ecr" {
  source = "./modules/ecr-repository"

  name_prefix          = "myapp-api"
  image_tag_mutability = "IMMUTABLE"
  scan_on_push         = true

  # Keep last 30 tagged images, expire untagged after 1 day
  max_tagged_image_count     = 30
  untagged_image_expiry_days = 1

  tags = {
    Environment = "production"
  }
}

# Use in ECS task definition:
# container_image = module.ecr.repository_url
```

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
