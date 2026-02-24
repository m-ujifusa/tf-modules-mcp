output "waf_arn" {
  description = "ARN of the WAFv2 Web ACL. Use to associate with CloudFront distributions."
  value       = aws_wafv2_web_acl.this.arn
}

output "waf_id" {
  description = "ID of the WAFv2 Web ACL."
  value       = aws_wafv2_web_acl.this.id
}

output "ip_set_arns" {
  description = "Map of IP set name to ARN."
  value       = { for name, ip_set in aws_wafv2_ip_set.this : name => ip_set.arn }
}
