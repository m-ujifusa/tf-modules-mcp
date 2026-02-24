output "trail_arn" {
  description = "ARN of the CloudTrail trail."
  value       = aws_cloudtrail.this.arn
}

output "trail_name" {
  description = "Name of the CloudTrail trail."
  value       = aws_cloudtrail.this.name
}

output "trail_id" {
  description = "ID of the CloudTrail trail (same as ARN)."
  value       = aws_cloudtrail.this.id
}

output "home_region" {
  description = "Region in which the trail was created."
  value       = aws_cloudtrail.this.home_region
}
