variable "name_prefix" {
  description = "Prefix for all resource names. Cluster name: '<name_prefix>-kafka'."
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for broker node placement. Number of subnets must match number_of_broker_nodes (one broker per subnet/AZ)."
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security group IDs for the broker nodes. Must allow Kafka ports (9092, 9094, 9098) from producer/consumer clients."
  type        = list(string)
}

variable "kafka_version" {
  description = "Apache Kafka version for the MSK cluster."
  type        = string
  default     = "3.6.0"
}

variable "instance_type" {
  description = "EC2 instance type for Kafka broker nodes (e.g., kafka.t3.small, kafka.m5.large, kafka.m5.4xlarge)."
  type        = string
  default     = "kafka.t3.small"
}

variable "number_of_broker_nodes" {
  description = "Number of broker nodes. Must match the number of AZs (typically 3). Must be a multiple of the number of AZs."
  type        = number
  default     = 3
}

variable "ebs_volume_size" {
  description = "EBS volume size in GB per broker node."
  type        = number
  default     = 20
}

variable "enable_iam_auth" {
  description = "Enable SASL/IAM authentication. Allows clients to authenticate using IAM roles. Recommended for AWS-native clients."
  type        = bool
  default     = true
}

variable "enable_tls_auth" {
  description = "Enable TLS mutual authentication (mTLS). Requires client certificates. Use alongside or instead of IAM auth."
  type        = bool
  default     = false
}

variable "kms_key_arn" {
  description = "ARN of the KMS key for encryption at rest. If null, the default AWS-managed key is used."
  type        = string
  default     = null
}

variable "log_group_name" {
  description = "CloudWatch log group name for broker logs. If null, CloudWatch logging is disabled."
  type        = string
  default     = null
}

variable "server_properties" {
  description = "Kafka broker server.properties content. These settings are applied via an MSK configuration resource."
  type        = string
  default     = <<-EOT
    auto.create.topics.enable=false
    default.replication.factor=3
    min.insync.replicas=2
    num.io.threads=8
    num.network.threads=5
    num.partitions=1
    num.replica.fetchers=2
    replica.lag.time.max.ms=30000
    socket.receive.buffer.bytes=102400
    socket.request.max.bytes=104857600
    socket.send.buffer.bytes=102400
    zookeeper.session.timeout.ms=18000
  EOT
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
