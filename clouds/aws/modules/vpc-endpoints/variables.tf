variable "name_prefix" {
  description = "Prefix applied to all resource names."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC to attach endpoints to."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC. Used to scope the endpoint security group ingress rule."
  type        = string
}

variable "region" {
  description = "AWS region (e.g., 'us-east-1'). Used to construct service endpoint names."
  type        = string
}

variable "route_table_ids" {
  description = "Route table IDs to associate with gateway endpoints (S3, DynamoDB)."
  type        = list(string)
  default     = []
}

variable "subnet_ids" {
  description = "Subnet IDs to place interface endpoint ENIs into. Typically private subnets."
  type        = list(string)
  default     = []
}

variable "gateway_endpoints" {
  description = "List of gateway endpoint service names to create (free). Supported: 's3', 'dynamodb'."
  type        = list(string)
  default     = ["s3", "dynamodb"]

  validation {
    condition     = alltrue([for s in var.gateway_endpoints : contains(["s3", "dynamodb"], s)])
    error_message = "gateway_endpoints must only contain 's3' and/or 'dynamodb'."
  }
}

variable "interface_endpoints" {
  description = "List of interface endpoint service names. E.g., ['ecr.api', 'ecr.dkr', 'ec2', 'secretsmanager', 'ssm', 'logs', 'kms', 'sts', 'execute-api']."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
