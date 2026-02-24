variable "name_prefix" {
  description = "Prefix for the topic name. Result: '<name_prefix>-topic'."
  type        = string
}

variable "display_name" {
  description = "Display name for the topic (shown in SMS messages). Max 10 chars for SMS."
  type        = string
  default     = null
}

variable "fifo_topic" {
  description = "Create a FIFO topic for strict ordering and deduplication."
  type        = bool
  default     = false
}

variable "content_based_deduplication" {
  description = "Enable content-based deduplication for FIFO topics."
  type        = bool
  default     = false
}

variable "kms_key_id" {
  description = "KMS key ID for server-side encryption. Use 'alias/aws/sns' for AWS-managed key."
  type        = string
  default     = null
}

variable "topic_policy" {
  description = "JSON topic policy. Use to allow cross-account publish or EventBridge access."
  type        = string
  default     = null
}

variable "http_success_feedback_role_arn" {
  description = "IAM role ARN for HTTP delivery status logging."
  type        = string
  default     = null
}

variable "subscriptions" {
  description = "List of topic subscriptions. Protocols: sqs, lambda, http, https, email, email-json, sms, application, firehose."
  type = list(object({
    protocol             = string
    endpoint             = string
    raw_message_delivery = optional(bool, false)
    filter_policy        = optional(string, null)
    filter_policy_scope  = optional(string, "MessageAttributes")
  }))
  default = []
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
