########################################
# IAM Role
########################################

output "role_arn" {
  description = "ARN of the IAM role. For IRSA: annotate the service account with `eks.amazonaws.com/role-arn: <this value>`. For Pod Identity: no annotation needed."
  value       = var.use_pod_identity ? aws_iam_role.pod_identity[0].arn : aws_iam_role.irsa[0].arn
}

output "role_name" {
  description = "Name of the IAM role. Use for attaching additional policies outside this module."
  value       = local.role_name_resolved
}

output "role_unique_id" {
  description = "Unique ID of the IAM role"
  value       = var.use_pod_identity ? aws_iam_role.pod_identity[0].unique_id : aws_iam_role.irsa[0].unique_id
}

########################################
# Identity Mode
########################################

output "identity_mode" {
  description = "Which identity mechanism is in use: 'irsa' or 'pod-identity'"
  value       = var.use_pod_identity ? "pod-identity" : "irsa"
}

output "pod_identity_association_id" {
  description = "ID of the Pod Identity association. Null when using IRSA."
  value       = try(aws_eks_pod_identity_association.this[0].association_id, null)
}
