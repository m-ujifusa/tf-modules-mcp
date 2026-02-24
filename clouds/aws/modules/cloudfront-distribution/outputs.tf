output "distribution_id" {
  description = "ID of the CloudFront distribution."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "ARN of the CloudFront distribution."
  value       = aws_cloudfront_distribution.this.arn
}

output "domain_name" {
  description = "CloudFront domain name (e.g., 'd111111abcdef8.cloudfront.net'). Use as CNAME target or alias."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "hosted_zone_id" {
  description = "CloudFront hosted zone ID (Z2FDTNDATAQYW2). Use for Route 53 alias records."
  value       = aws_cloudfront_distribution.this.hosted_zone_id
}

output "etag" {
  description = "Current version identifier of the distribution."
  value       = aws_cloudfront_distribution.this.etag
}

output "oac_ids" {
  description = "Map of origin_id → OAC ID for S3 origins. Use in S3 bucket policies."
  value       = { for k, v in aws_cloudfront_origin_access_control.s3 : k => v.id }
}
