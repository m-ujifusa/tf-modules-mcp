########################################
# Auto Scaling Group
########################################

output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.this.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.this.arn
}

########################################
# Launch Template
########################################

output "launch_template_id" {
  description = "ID of the launch template"
  value       = aws_launch_template.this.id
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template"
  value       = aws_launch_template.this.latest_version
}

########################################
# Security
########################################

output "security_group_id" {
  description = "ID of the instance security group. Use to create ingress rules from other resources (e.g., ALB)."
  value       = aws_security_group.instance.id
}

########################################
# IAM
########################################

output "instance_role_arn" {
  description = "ARN of the instance IAM role. Use for attaching additional policies."
  value       = aws_iam_role.instance.arn
}

output "instance_role_name" {
  description = "Name of the instance IAM role."
  value       = aws_iam_role.instance.name
}

output "instance_profile_arn" {
  description = "ARN of the instance profile."
  value       = aws_iam_instance_profile.this.arn
}
