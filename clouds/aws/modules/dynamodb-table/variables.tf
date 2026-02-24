variable "name_prefix" {
  description = "Prefix for the table name. Result: '<name_prefix>-<table_name>'."
  type        = string
}

variable "table_name" {
  description = "Name component for the DynamoDB table (appended to name_prefix)."
  type        = string
}

variable "billing_mode" {
  description = "Billing mode. 'PAY_PER_REQUEST' (on-demand) is simpler; 'PROVISIONED' is more predictable at scale."
  type        = string
  default     = "PAY_PER_REQUEST"

  validation {
    condition     = contains(["PAY_PER_REQUEST", "PROVISIONED"], var.billing_mode)
    error_message = "billing_mode must be 'PAY_PER_REQUEST' or 'PROVISIONED'."
  }
}

variable "hash_key" {
  description = "Partition key attribute name."
  type        = string
}

variable "range_key" {
  description = "Sort key attribute name. Optional."
  type        = string
  default     = null
}

variable "attributes" {
  description = "List of attribute definitions for keys and indexes. Type: S (String), N (Number), B (Binary)."
  type = list(object({
    name = string
    type = string
  }))
}

variable "read_capacity" {
  description = "Provisioned read capacity units. Only used when billing_mode = PROVISIONED."
  type        = number
  default     = 5
}

variable "write_capacity" {
  description = "Provisioned write capacity units. Only used when billing_mode = PROVISIONED."
  type        = number
  default     = 5
}

variable "enable_autoscaling" {
  description = "Enable Application Auto Scaling for provisioned capacity."
  type        = bool
  default     = false
}

variable "autoscaling_read_max" {
  description = "Maximum read capacity for autoscaling."
  type        = number
  default     = 100
}

variable "autoscaling_write_max" {
  description = "Maximum write capacity for autoscaling."
  type        = number
  default     = 100
}

variable "ttl_attribute" {
  description = "Attribute name for TTL (item expiration). The attribute must contain a Unix epoch timestamp."
  type        = string
  default     = null
}

variable "local_secondary_indexes" {
  description = "Local secondary indexes (share partition key, different range key). Max 5. Must be defined at table creation."
  type = list(object({
    name               = string
    range_key          = string
    projection_type    = optional(string, "ALL")
    non_key_attributes = optional(list(string), null)
  }))
  default = []
}

variable "global_secondary_indexes" {
  description = "Global secondary indexes (own partition + optional range key). Max 20."
  type = list(object({
    name               = string
    hash_key           = string
    range_key          = optional(string, null)
    projection_type    = optional(string, "ALL")
    non_key_attributes = optional(list(string), null)
    read_capacity      = optional(number, null)
    write_capacity     = optional(number, null)
  }))
  default = []
}

variable "kms_key_arn" {
  description = "KMS key ARN for encryption. If null, uses AWS-managed DynamoDB key."
  type        = string
  default     = null
}

variable "enable_pitr" {
  description = "Enable point-in-time recovery (35-day restore window). Recommended for production."
  type        = bool
  default     = true
}

variable "stream_view_type" {
  description = "DynamoDB Streams view type. Null = disabled. Values: KEYS_ONLY, NEW_IMAGE, OLD_IMAGE, NEW_AND_OLD_IMAGES."
  type        = string
  default     = null
}

variable "deletion_protection" {
  description = "Prevent accidental table deletion. Recommended for production."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
