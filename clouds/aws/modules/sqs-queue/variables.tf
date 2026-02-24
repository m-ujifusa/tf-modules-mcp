variable "name_prefix" {
  description = "Prefix for queue names. Result: '<name_prefix>-queue' (or .fifo for FIFO queues)."
  type        = string
}

variable "fifo_queue" {
  description = "Create a FIFO queue (exactly-once delivery, ordered). Standard queues are best-effort ordered."
  type        = bool
  default     = false
}

variable "content_based_deduplication" {
  description = "Enable content-based deduplication for FIFO queues. Ignored for standard queues."
  type        = bool
  default     = false
}

variable "visibility_timeout_seconds" {
  description = "Duration a message is invisible after being received. Should be >= your Lambda/consumer timeout."
  type        = number
  default     = 30
}

variable "message_retention_seconds" {
  description = "How long SQS retains messages. Min 60s, max 1,209,600s (14 days)."
  type        = number
  default     = 345600  # 4 days
}

variable "max_message_size" {
  description = "Maximum message size in bytes. Max 262,144 (256KB). Use S3 for larger payloads."
  type        = number
  default     = 262144
}

variable "delay_seconds" {
  description = "Delay before a new message is available. 0 = immediate delivery."
  type        = number
  default     = 0
}

variable "receive_wait_time_seconds" {
  description = "Long polling wait time. 20s recommended to reduce empty receives and cost."
  type        = number
  default     = 20
}

variable "kms_key_id" {
  description = "KMS key ID or ARN for SSE-KMS encryption. Use 'alias/aws/sqs' for AWS-managed key."
  type        = string
  default     = null
}

variable "create_dlq" {
  description = "Create a dead letter queue for failed message handling."
  type        = bool
  default     = true
}

variable "max_receive_count" {
  description = "Number of times a message can be received before being moved to the DLQ."
  type        = number
  default     = 3
}

variable "queue_policy" {
  description = "JSON queue policy. Use to allow SNS, EventBridge, or cross-account access."
  type        = string
  default     = null
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
