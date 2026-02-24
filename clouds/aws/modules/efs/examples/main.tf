########################################
# EFS -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo (100GB) | Use case                       |
# |----------------------------------------|-----------------|--------------------------------|
# | Bursting, Standard, backups on         | ~$30            | General shared storage         |
# | Bursting, IA lifecycle (30 days)       | ~$10            | Mixed hot/cold file workloads  |
# | Provisioned throughput (100 MiB/s)     | ~$630           | Latency-sensitive ML training  |
#

########################################
# Shared Application Storage
########################################

module "app_efs" {
  source = "../"

  name_prefix        = "myapp-prod"
  subnet_ids         = ["subnet-0abc123", "subnet-0def456", "subnet-0ghi789"]
  security_group_ids = ["sg-0abc123ef"]

  encrypted       = true
  kms_key_arn     = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"
  performance_mode = "generalPurpose"
  throughput_mode  = "bursting"
  enable_backup    = true

  lifecycle_policies = [
    {
      transition_to_ia      = "AFTER_30_DAYS"
      transition_to_primary = "AFTER_1_ACCESS"
    }
  ]

  tags = {
    Environment = "production"
    Service     = "app-shared-storage"
  }
}

########################################
# EFS with Access Points (ECS/EKS)
########################################

module "ecs_efs" {
  source = "../"

  name_prefix        = "myapp-prod"
  subnet_ids         = ["subnet-0abc123", "subnet-0def456"]
  security_group_ids = ["sg-0abc123ef"]

  encrypted   = true
  enable_backup = true

  access_points = [
    {
      name        = "app-data"
      path        = "/data"
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "755"
    },
    {
      name        = "app-config"
      path        = "/config"
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "755"
    }
  ]

  tags = {
    Environment = "production"
    Service     = "ecs-shared-storage"
  }
}

########################################
# High-Throughput EFS (ML/HPC)
########################################

module "ml_efs" {
  source = "../"

  name_prefix        = "ml-training"
  subnet_ids         = ["subnet-0abc123"]
  security_group_ids = ["sg-0abc123ef"]

  encrypted                       = true
  performance_mode                = "maxIO"
  throughput_mode                 = "provisioned"
  provisioned_throughput_in_mibps = 100

  enable_backup = false

  tags = {
    Environment = "production"
    Service     = "ml-training"
    CostCenter  = "ai-research"
  }
}
