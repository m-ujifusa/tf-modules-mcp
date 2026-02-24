########################################
# OpenSearch Domain Module
########################################
#
# Approximate monthly costs (us-east-1):
#   t3.medium.search (1 node):    ~$50/month
#   r6g.large.search (3 nodes):   ~$540/month
#   EBS storage (gp3):            $0.08/GB/month
#   Dedicated master (3x):        ~$150/month additional
#
#   Typical cost:
#     Dev (1x t3.medium, 20GB):   ~$52/month
#     Prod (3x r6g.large, 100GB): ~$568/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "opensearch"
  })

  domain_name = "${var.name_prefix}-os"
}

########################################
# OpenSearch Domain
########################################

resource "aws_opensearch_domain" "this" {
  domain_name    = local.domain_name
  engine_version = var.engine_version

  cluster_config {
    instance_type            = var.instance_type
    instance_count           = var.instance_count
    dedicated_master_enabled = var.dedicated_master_enabled
    master_instance_type     = var.dedicated_master_enabled ? var.master_instance_type : null
    master_count             = var.dedicated_master_enabled ? var.master_count : null
    zone_awareness_enabled   = var.zone_awareness_enabled

    dynamic "zone_awareness_config" {
      for_each = var.zone_awareness_enabled ? [1] : []
      content {
        availability_zone_count = var.availability_zone_count
      }
    }
  }

  ebs_options {
    ebs_enabled = true
    volume_type = var.volume_type
    volume_size = var.volume_size
  }

  dynamic "vpc_options" {
    for_each = var.vpc_enabled ? [1] : []
    content {
      subnet_ids         = var.subnet_ids
      security_group_ids = var.security_group_ids
    }
  }

  encrypt_at_rest {
    enabled    = true
    kms_key_id = var.kms_key_arn
  }

  node_to_node_encryption {
    enabled = true
  }

  advanced_security_options {
    enabled                        = var.fine_grained_access_control
    internal_user_database_enabled = false

    dynamic "master_user_options" {
      for_each = var.fine_grained_access_control && var.master_user_arn != null ? [1] : []
      content {
        master_user_arn = var.master_user_arn
      }
    }
  }

  domain_endpoint_options {
    enforce_https       = true
    tls_security_policy = "Policy-Min-TLS-1-2-2019-07"
  }

  dynamic "log_publishing_options" {
    for_each = var.log_group_arn != null ? var.log_types : []
    content {
      log_type                 = log_publishing_options.value
      cloudwatch_log_group_arn = var.log_group_arn
    }
  }

  tags = merge(local.common_tags, {
    Name = local.domain_name
  })
}

########################################
# Domain Access Policy
########################################

resource "aws_opensearch_domain_policy" "this" {
  count = var.access_policy != null ? 1 : 0

  domain_name     = aws_opensearch_domain.this.domain_name
  access_policies = var.access_policy
}
