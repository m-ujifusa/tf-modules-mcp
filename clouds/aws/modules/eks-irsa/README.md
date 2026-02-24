# EKS IRSA / Pod Identity

This module creates an IAM role for Kubernetes service accounts using either IRSA (IAM Roles for Service Accounts) or Pod Identity. It enables Kubernetes pods to assume AWS IAM roles for secure access to AWS services without requiring long-lived credentials.

Supports both identity mechanisms: IRSA uses OIDC federation (established, widely compatible), while Pod Identity uses the newer EKS-managed agent approach (simpler setup, fewer moving parts). The module handles trust policies, managed policy attachments, and optional inline policies.

<!-- BEGIN_TF_DOCS -->

## Cost Summary

Both IRSA and Pod Identity are free. The components have no direct costs:
- IAM role: Free
- OIDC federation (IRSA): Free
- Pod Identity association: Free
- STS AssumeRole calls: Free

Total: $0/mo for the identity plumbing itself. You only pay for the AWS services the role grants access to (S3, DynamoDB, SQS, etc.).

## Usage

```hcl
# IRSA example -- AWS Load Balancer Controller
module "irsa_lb_controller" {
  source = "../"

  name_prefix      = "myapp-prod"
  role_name_suffix = "aws-lb-controller"

  use_pod_identity = false

  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url

  service_account_namespace = "kube-system"
  service_account_name      = "aws-load-balancer-controller"

  policy_arns = [aws_iam_policy.lb_controller.arn]

  tags = {
    Environment = "production"
  }
}
```

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.5.0 |
| aws | ~> 5.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| name_prefix | Prefix applied to all resource names (e.g., 'myapp-prod') | `string` | n/a | yes |
| role_name_suffix | Suffix appended to the IAM role name. Combined as '{name_prefix}-{role_name_suffix}'. Should describe the service (e.g., 'external-dns', 'cert-manager', 'app-backend'). | `string` | n/a | yes |
| use_pod_identity | Use EKS Pod Identity instead of IRSA. Requires the `eks-pod-identity-agent` addon on the cluster. Simpler setup but newer -- default to false for compatibility. | `bool` | `false` | no |
| cluster_name | Name of the EKS cluster. Required when use_pod_identity is true. | `string` | `null` | no |
| oidc_provider_arn | ARN of the EKS OIDC provider. Required when use_pod_identity is false. Get this from the eks-cluster module output `oidc_provider_arn`. | `string` | `null` | no |
| oidc_provider_url | URL of the EKS OIDC provider (without https://). Required when use_pod_identity is false. Get this from the eks-cluster module output `oidc_provider_url`. | `string` | `null` | no |
| service_account_namespace | Kubernetes namespace of the service account that will assume this role. | `string` | n/a | yes |
| service_account_name | Name of the Kubernetes service account that will assume this role. Use '*' to allow any service account in the namespace (less secure, IRSA only). | `string` | n/a | yes |
| policy_arns | List of IAM policy ARNs to attach to the role. Use AWS managed policies or custom policy ARNs. | `list(string)` | `[]` | no |
| inline_policy | Optional inline IAM policy JSON document. Use for one-off policies that don't warrant a standalone managed policy. | `string` | `null` | no |
| tags | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| role_arn | ARN of the IAM role. For IRSA: annotate the service account with `eks.amazonaws.com/role-arn: <this value>`. For Pod Identity: no annotation needed. |
| role_name | Name of the IAM role. Use for attaching additional policies outside this module. |
| role_unique_id | Unique ID of the IAM role |
| identity_mode | Which identity mechanism is in use: 'irsa' or 'pod-identity' |
| pod_identity_association_id | ID of the Pod Identity association. Null when using IRSA. |

<!-- END_TF_DOCS -->
