variable "name_prefix" {
  description = "Prefix for the OpenSearch domain name. Full name: '<name_prefix>-os'. Max 28 chars total."
  type        = string
}

variable "engine_version" {
  description = "OpenSearch or Elasticsearch engine version (e.g., 'OpenSearch_2.13', 'Elasticsearch_7.10')."
  type        = string
  default     = "OpenSearch_2.13"
}

variable "instance_type" {
  description = "Instance type for data nodes. See https://aws.amazon.com/opensearch-service/pricing/ for supported types."
  type        = string
  default     = "t3.medium.search"
}

variable "instance_count" {
  description = "Number of data nodes in the domain. Use 3 for production with zone awareness."
  type        = number
  default     = 1
}

variable "dedicated_master_enabled" {
  description = "Enable dedicated master nodes. Recommended for production clusters with 10+ data nodes."
  type        = bool
  default     = false
}

variable "master_instance_type" {
  description = "Instance type for dedicated master nodes. Only used when dedicated_master_enabled=true."
  type        = string
  default     = "t3.medium.search"
}

variable "master_count" {
  description = "Number of dedicated master nodes. Must be an odd number (3 or 5). Only used when dedicated_master_enabled=true."
  type        = number
  default     = 3
}

variable "zone_awareness_enabled" {
  description = "Enable multi-AZ zone awareness. Requires instance_count to be a multiple of availability_zone_count."
  type        = bool
  default     = false
}

variable "availability_zone_count" {
  description = "Number of AZs for zone awareness. Must be 2 or 3. Only used when zone_awareness_enabled=true."
  type        = number
  default     = 2
}

variable "volume_type" {
  description = "EBS volume type for data nodes. 'gp3' is recommended for cost/performance balance."
  type        = string
  default     = "gp3"
}

variable "volume_size" {
  description = "EBS volume size in GB per data node."
  type        = number
  default     = 20
}

variable "vpc_enabled" {
  description = "Deploy the domain inside a VPC. Recommended for production. Requires subnet_ids and security_group_ids."
  type        = bool
  default     = false
}

variable "subnet_ids" {
  description = "List of subnet IDs for VPC deployment. Must match availability_zone_count when zone awareness is enabled. Only used when vpc_enabled=true."
  type        = list(string)
  default     = []
}

variable "security_group_ids" {
  description = "List of security group IDs for VPC deployment. Only used when vpc_enabled=true."
  type        = list(string)
  default     = []
}

variable "fine_grained_access_control" {
  description = "Enable fine-grained access control. Required for production. Requires master_user_arn or internal user database."
  type        = bool
  default     = false
}

variable "master_user_arn" {
  description = "ARN of the IAM entity (role/user) to use as the master user. Only used when fine_grained_access_control=true."
  type        = string
  default     = null
}

variable "kms_key_arn" {
  description = "ARN of the KMS key for encryption at rest. If null, the default AWS-managed key is used."
  type        = string
  default     = null
}

variable "log_types" {
  description = "List of log types to publish to CloudWatch. Requires log_group_arn."
  type        = list(string)
  default     = ["INDEX_SLOW_LOGS", "SEARCH_SLOW_LOGS", "ES_APPLICATION_LOGS"]
}

variable "log_group_arn" {
  description = "ARN of the CloudWatch log group for log publishing. If null, log publishing is disabled."
  type        = string
  default     = null
}

variable "access_policy" {
  description = "JSON access policy document for the domain. If null, no domain policy is applied."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
