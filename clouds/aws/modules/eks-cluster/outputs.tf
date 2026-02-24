########################################
# Cluster
########################################

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.this.arn
}

output "cluster_version" {
  description = "Kubernetes version of the cluster"
  value       = aws_eks_cluster.this.version
}

output "cluster_endpoint" {
  description = "Endpoint URL for the EKS API server"
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64-encoded certificate data for the cluster CA. Used in kubeconfig."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_platform_version" {
  description = "Platform version of the EKS cluster (e.g., eks.1)"
  value       = aws_eks_cluster.this.platform_version
}

########################################
# Security
########################################

output "cluster_security_group_id" {
  description = "ID of the additional cluster security group (custom rules)"
  value       = aws_security_group.cluster.id
}

output "cluster_primary_security_group_id" {
  description = "ID of the EKS-managed cluster security group (auto-created by EKS, shared with nodes)"
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "cluster_iam_role_arn" {
  description = "ARN of the IAM role used by the EKS cluster"
  value       = aws_iam_role.cluster.arn
}

########################################
# OIDC / IRSA
########################################

output "oidc_provider_arn" {
  description = "ARN of the OIDC identity provider. Used to create IRSA trust policies."
  value       = aws_iam_openid_connect_provider.cluster.arn
}

output "oidc_provider_url" {
  description = "URL of the OIDC identity provider (without https:// prefix). Used in IAM trust policy conditions."
  value       = replace(aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")
}

########################################
# Encryption
########################################

output "kms_key_arn" {
  description = "ARN of the KMS key used for secrets encryption. Null if encryption is disabled or a pre-existing key was provided."
  value       = try(aws_kms_key.eks[0].arn, null)
}

########################################
# Logging
########################################

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch Log Group for control plane logs"
  value       = aws_cloudwatch_log_group.cluster.name
}
