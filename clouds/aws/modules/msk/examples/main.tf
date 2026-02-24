########################################
# MSK (Kafka) -- Example Configurations
########################################
#
# | Configuration                               | Cost/mo  | Use case                           |
# |---------------------------------------------|----------|------------------------------------|
# | 3x kafka.t3.small, 20GB, IAM auth           | ~$159    | Development / low-throughput       |
# | 3x kafka.m5.large, 100GB, IAM auth          | ~$570    | Production standard workloads      |
# | 3x kafka.m5.4xlarge, 500GB, IAM + TLS auth  | ~$2,310  | High-throughput production          |
#

########################################
# Development Cluster
########################################

module "kafka_dev" {
  source = "../"

  name_prefix            = "myapp-dev"
  subnet_ids             = ["subnet-0abc123", "subnet-0def456", "subnet-0ghi789"]
  security_group_ids     = ["sg-0abc123ef"]
  kafka_version          = "3.6.0"
  instance_type          = "kafka.t3.small"
  number_of_broker_nodes = 3
  ebs_volume_size        = 20
  enable_iam_auth        = true

  tags = {
    Environment = "development"
  }
}

########################################
# Production Cluster (IAM Auth + Logging)
########################################

module "kafka_prod" {
  source = "../"

  name_prefix            = "myapp-prod"
  subnet_ids             = ["subnet-0abc123", "subnet-0def456", "subnet-0ghi789"]
  security_group_ids     = ["sg-0abc123ef"]
  kafka_version          = "3.6.0"
  instance_type          = "kafka.m5.large"
  number_of_broker_nodes = 3
  ebs_volume_size        = 100

  enable_iam_auth = true
  kms_key_arn     = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"
  log_group_name  = "/aws/msk/myapp-prod-kafka"

  server_properties = <<-EOT
    auto.create.topics.enable=false
    default.replication.factor=3
    min.insync.replicas=2
    num.partitions=6
    log.retention.hours=168
  EOT

  tags = {
    Environment = "production"
    Service     = "event-streaming"
  }
}

########################################
# High-Throughput Cluster (IAM + TLS Auth)
########################################

module "kafka_high_throughput" {
  source = "../"

  name_prefix            = "myapp-prod-ht"
  subnet_ids             = ["subnet-0abc123", "subnet-0def456", "subnet-0ghi789"]
  security_group_ids     = ["sg-0abc123ef"]
  kafka_version          = "3.6.0"
  instance_type          = "kafka.m5.4xlarge"
  number_of_broker_nodes = 3
  ebs_volume_size        = 500

  enable_iam_auth = true
  enable_tls_auth = true
  kms_key_arn     = "arn:aws:kms:us-east-1:111122223333:key/example-key-id"
  log_group_name  = "/aws/msk/myapp-prod-ht-kafka"

  tags = {
    Environment = "production"
    Tier        = "high-throughput"
  }
}
