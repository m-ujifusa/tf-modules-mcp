########################################
# Node Group
########################################

output "node_group_name" {
  description = "Name of the EKS managed node group"
  value       = aws_eks_node_group.this.node_group_name
}

output "node_group_arn" {
  description = "ARN of the EKS managed node group"
  value       = aws_eks_node_group.this.arn
}

output "node_group_status" {
  description = "Status of the node group"
  value       = aws_eks_node_group.this.status
}

########################################
# Scaling
########################################

output "autoscaling_group_names" {
  description = "Names of the underlying Auto Scaling Groups. Useful for Cluster Autoscaler discovery tags."
  value       = [for group in aws_eks_node_group.this.resources[0].autoscaling_groups : group.name]
}

########################################
# IAM
########################################

output "node_role_arn" {
  description = "ARN of the IAM role used by the nodes. Use for additional policy attachments (e.g., S3 access, CloudWatch agent)."
  value       = aws_iam_role.node.arn
}

output "node_role_name" {
  description = "Name of the IAM role used by the nodes."
  value       = aws_iam_role.node.name
}

########################################
# Launch Template
########################################

output "launch_template_id" {
  description = "ID of the launch template"
  value       = aws_launch_template.node.id
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template"
  value       = aws_launch_template.node.latest_version
}
