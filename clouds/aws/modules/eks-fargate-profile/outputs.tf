########################################
# Fargate Profile
########################################

output "fargate_profile_name" {
  description = "Name of the Fargate profile"
  value       = aws_eks_fargate_profile.this.fargate_profile_name
}

output "fargate_profile_arn" {
  description = "ARN of the Fargate profile"
  value       = aws_eks_fargate_profile.this.arn
}

output "fargate_profile_status" {
  description = "Status of the Fargate profile"
  value       = aws_eks_fargate_profile.this.status
}

########################################
# IAM
########################################

output "pod_execution_role_arn" {
  description = "ARN of the Fargate pod execution IAM role"
  value       = aws_iam_role.pod_execution.arn
}

output "pod_execution_role_name" {
  description = "Name of the Fargate pod execution IAM role"
  value       = aws_iam_role.pod_execution.name
}
