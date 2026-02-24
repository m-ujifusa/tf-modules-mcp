########################################
# OpenSearch -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo  | Use case                          |
# |----------------------------------------|----------|-----------------------------------|
# | 1x t3.medium, 20GB, public             | ~$52     | Development / small workloads     |
# | 3x r6g.large.search, 100GB, VPC        | ~$568    | Production search cluster         |
# | 3x r6g.large + 3 masters, zone aware   | ~$718    | HA production with master nodes   |
#

########################################
# Development Domain (Single Node, Public)
########################################

module "opensearch_dev" {
  source = "../"

  name_prefix    = "myapp-dev"
  engine_version = "OpenSearch_2.13"
  instance_type  = "t3.medium.search"
  instance_count = 1
  volume_size    = 20

  vpc_enabled                 = false
  fine_grained_access_control = false

  tags = {
    Environment = "development"
  }
}

########################################
# Production Domain (Multi-AZ, VPC)
########################################

module "opensearch_prod" {
  source = "../"

  name_prefix    = "myapp-prod"
  engine_version = "OpenSearch_2.13"
  instance_type  = "r6g.large.search"
  instance_count = 3

  zone_awareness_enabled  = true
  availability_zone_count = 3

  volume_type = "gp3"
  volume_size = 100

  vpc_enabled        = true
  subnet_ids         = ["subnet-0abc123", "subnet-0def456", "subnet-0ghi789"]
  security_group_ids = ["sg-0abc123ef"]

  fine_grained_access_control = true
  master_user_arn             = "arn:aws:iam::111122223333:role/opensearch-admin"

  kms_key_arn   = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"
  log_group_arn = "arn:aws:logs:us-east-1:111122223333:log-group:/aws/opensearch/myapp-prod"

  tags = {
    Environment = "production"
    Service     = "search"
  }
}

########################################
# HA Production Domain (Dedicated Masters)
########################################

module "opensearch_ha" {
  source = "../"

  name_prefix    = "myapp-ha"
  engine_version = "OpenSearch_2.13"
  instance_type  = "r6g.large.search"
  instance_count = 3

  dedicated_master_enabled = true
  master_instance_type     = "r6g.large.search"
  master_count             = 3

  zone_awareness_enabled  = true
  availability_zone_count = 3

  volume_type = "gp3"
  volume_size = 200

  vpc_enabled        = true
  subnet_ids         = ["subnet-0abc123", "subnet-0def456", "subnet-0ghi789"]
  security_group_ids = ["sg-0abc123ef"]

  fine_grained_access_control = true
  master_user_arn             = "arn:aws:iam::111122223333:role/opensearch-admin"

  tags = {
    Environment = "production"
    Tier        = "ha"
  }
}
