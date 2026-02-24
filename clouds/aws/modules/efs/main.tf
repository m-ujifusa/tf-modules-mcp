########################################
# EFS (Elastic File System) Module
########################################
#
# Approximate monthly costs:
#   Storage (Standard):             $0.30/GB/month
#   Storage (Infrequent Access):    $0.025/GB/month
#   Provisioned throughput:         $6.00/MiB/s/month
#   Replication:                    $0.30/GB/month (replicated)
#
#   Typical cost (100GB, bursting):
#     Standard:                     ~$30/month
#     With IA lifecycle (60 days):  ~$10/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "efs"
  })
}

########################################
# EFS File System
########################################

resource "aws_efs_file_system" "this" {
  encrypted        = var.encrypted
  kms_key_id       = var.kms_key_arn
  performance_mode = var.performance_mode
  throughput_mode  = var.throughput_mode

  provisioned_throughput_in_mibps = var.throughput_mode == "provisioned" ? var.provisioned_throughput_in_mibps : null

  dynamic "lifecycle_policy" {
    for_each = var.lifecycle_policies
    content {
      transition_to_ia                    = lifecycle_policy.value.transition_to_ia
      transition_to_primary_storage_class = lifecycle_policy.value.transition_to_primary
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-efs"
  })
}

########################################
# Mount Targets
########################################

resource "aws_efs_mount_target" "this" {
  for_each = { for idx, subnet in var.subnet_ids : tostring(idx) => subnet }

  file_system_id  = aws_efs_file_system.this.id
  subnet_id       = each.value
  security_groups = var.security_group_ids
}

########################################
# Access Points
########################################

resource "aws_efs_access_point" "this" {
  for_each = { for ap in var.access_points : ap.name => ap }

  file_system_id = aws_efs_file_system.this.id

  root_directory {
    path = each.value.path
    creation_info {
      owner_uid   = each.value.owner_uid
      owner_gid   = each.value.owner_gid
      permissions = each.value.permissions
    }
  }

  posix_user {
    uid = each.value.owner_uid
    gid = each.value.owner_gid
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-efs-ap-${each.key}"
  })
}

########################################
# Backup Policy
########################################

resource "aws_efs_backup_policy" "this" {
  file_system_id = aws_efs_file_system.this.id

  backup_policy {
    status = var.enable_backup ? "ENABLED" : "DISABLED"
  }
}
