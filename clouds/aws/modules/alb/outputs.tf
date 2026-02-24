output "alb_arn" {
  description = "ARN of the Application Load Balancer."
  value       = aws_lb.this.arn
}

output "alb_dns_name" {
  description = "DNS name of the ALB. Create a CNAME or alias record pointing here."
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Canonical hosted zone ID of the ALB. Use for Route 53 alias records."
  value       = aws_lb.this.zone_id
}

output "alb_name" {
  description = "Name of the ALB."
  value       = aws_lb.this.name
}

output "target_group_arns" {
  description = "Map of target group name → ARN."
  value       = { for k, v in aws_lb_target_group.this : k => v.arn }
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener (if certificate_arn was provided)."
  value       = length(aws_lb_listener.https) > 0 ? aws_lb_listener.https[0].arn : null
}

output "http_listener_arn" {
  description = "ARN of the HTTP listener."
  value       = length(aws_lb_listener.http_only) > 0 ? aws_lb_listener.http_only[0].arn : (length(aws_lb_listener.http) > 0 ? aws_lb_listener.http[0].arn : null)
}
