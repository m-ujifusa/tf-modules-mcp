output "certificate_arn" {
  description = "ARN of the ACM certificate. Pass to ALB listeners, CloudFront, API Gateway."
  value       = aws_acm_certificate.this.arn
}

output "certificate_domain" {
  description = "Primary domain name of the certificate."
  value       = aws_acm_certificate.this.domain_name
}

output "validation_record_fqdns" {
  description = "DNS FQDNs of the validation records created in Route 53."
  value       = [for record in aws_route53_record.validation : record.fqdn]
}

output "certificate_status" {
  description = "Status of the certificate (PENDING_VALIDATION, ISSUED, etc.)."
  value       = aws_acm_certificate.this.status
}
