output "key_id" {
  description = "ID of the KMS key. Use in aws_s3_bucket_server_side_encryption_configuration and similar resources."
  value       = aws_kms_key.this.key_id
}

output "key_arn" {
  description = "ARN of the KMS key. Use in IAM policies and resource encryption configurations."
  value       = aws_kms_key.this.arn
}

output "alias_arn" {
  description = "ARN of the KMS alias."
  value       = aws_kms_alias.this.arn
}

output "replica_key_arn" {
  description = "ARN of the replica KMS key. Null when multi_region=false or replica_region is not set."
  value       = length(aws_kms_replica_key.this) > 0 ? aws_kms_replica_key.this[0].arn : null
}
