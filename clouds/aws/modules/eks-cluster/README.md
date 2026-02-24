# EKS Cluster Module

Creates a fully managed Amazon EKS Kubernetes cluster with optional secrets encryption, control plane logging, and IAM Roles for Service Accounts (IRSA) support. Includes automatic creation of IAM roles, security groups, CloudWatch log groups, and OIDC provider for pod-level IAM access.

## Cost Summary

**Control Plane Only (no compute nodes):**
- **EKS Control Plane**: $0.10/hr (~$73/mo) - fixed and unavoidable
- **With Encryption**: ~$74/mo ($1/mo KMS key + $0.03 per 10k API calls)
- **Without Encryption**: ~$73/mo
- **Logging**: Depends on enabled log types and cluster activity
  - Minimal cluster (dev): $5-15/mo
  - Active cluster (prod): $20-80/mo
  - All 5 log types, busy cluster: $100+/mo

**Typical Production Setup**: $95-175/mo (control plane + encryption + all logs). Node costs (EC2/Fargate) are separate.

## Usage Example

```hcl
module "eks_cluster" {
  source = "./modules/eks-cluster"

  # General
  name_prefix    = "myapp-prod"
  cluster_version = "1.31"

  # Networking - use private subnets in production
  vpc_id   = aws_vpc.main.id
  subnet_ids = [
    aws_subnet.private_az1.id,
    aws_subnet.private_az2.id,
    aws_subnet.private_az3.id
  ]

  # Endpoint Access - restrict to VPC only for production
  endpoint_public_access  = false
  endpoint_private_access = true
  public_access_cidrs     = []

  # Logging - full audit trail for production
  enabled_log_types   = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  log_retention_days  = 90

  # Encryption - enable secrets encryption
  enable_secrets_encryption = true
  kms_key_arn              = null  # Creates a new key

  # Addons - default vpc-cni, coredns, kube-proxy
  cluster_addons = {
    vpc-cni = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    coredns = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
    kube-proxy = {
      resolve_conflicts_on_update = "OVERWRITE"
    }
  }

  # Access Control
  authentication_mode = "API_AND_CONFIG_MAP"
  access_entries = {
    admin = {
      principal_arn = "arn:aws:iam::123456789012:role/admin-role"
      type          = "STANDARD"
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type       = "CLUSTER"
            namespaces = []
          }
        }
      }
    }
  }

  # Tags
  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
```

<!-- BEGIN_TF_DOCS -->

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.0 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | ~> 4.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | ~> 5.0 |
| <a name="provider_tls"></a> [tls](#provider\_tls) | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix applied to all resource names (e.g., 'myapp-prod') | `string` | n/a | yes |
| <a name="input_cluster_version"></a> [cluster\_version](#input\_cluster\_version) | Kubernetes version for the EKS cluster. AWS supports N-3 minor versions. Check `aws eks describe-addon-versions` for compatibility. | `string` | `"1.31"` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | ID of the VPC where the cluster will be created. | `string` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | List of subnet IDs for the EKS control plane ENIs. Use private subnets for production. Must span at least 2 AZs. | `list(string)` | n/a | yes |
| <a name="input_endpoint_public_access"></a> [endpoint\_public\_access](#input\_endpoint\_public\_access) | Enable public API server endpoint. Set false for production clusters accessed only via VPN/bastion. | `bool` | `true` | no |
| <a name="input_endpoint_private_access"></a> [endpoint\_private\_access](#input\_endpoint\_private\_access) | Enable private API server endpoint. Required if workloads in the VPC need to reach the API server without going through the internet. | `bool` | `true` | no |
| <a name="input_public_access_cidrs"></a> [public\_access\_cidrs](#input\_public\_access\_cidrs) | CIDR blocks allowed to reach the public API endpoint. Only applies when endpoint_public_access is true. Default allows all -- restrict to your IP/office CIDR in production. | `list(string)` | `["0.0.0.0/0"]` | no |
| <a name="input_enabled_log_types"></a> [enabled\_log\_types](#input\_enabled\_log\_types) | List of EKS control plane log types to enable. Options: api, audit, authenticator, controllerManager, scheduler. All enabled by default -- disable selectively to reduce CloudWatch costs. | `list(string)` | `["api", "audit", "authenticator", "controllerManager", "scheduler"]` | no |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Number of days to retain control plane logs in CloudWatch. Common values: 7 (dev), 30 (staging), 90 (production). | `number` | `30` | no |
| <a name="input_enable_secrets_encryption"></a> [enable\_secrets\_encryption](#input\_enable\_secrets\_encryption) | Enable envelope encryption of Kubernetes secrets using a KMS key. Adds ~$1/mo for the KMS key plus $0.03 per 10k API calls. | `bool` | `true` | no |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of an existing KMS key for secrets encryption. If null and enable_secrets_encryption is true, a new key is created. | `string` | `null` | no |
| <a name="input_cluster_addons"></a> [cluster\_addons](#input\_cluster\_addons) | Map of EKS managed addons to install. Key is addon name, value is an object with optional `addon_version` and `resolve_conflicts_on_update`. Defaults include vpc-cni, coredns, and kube-proxy. | <pre>map(object({<br>    addon_version               = optional(string)<br>    resolve_conflicts_on_update = optional(string, "OVERWRITE")<br>  }))</pre> | <pre>{<br>  "coredns": {<br>    "resolve_conflicts_on_update": "OVERWRITE"<br>  },<br>  "kube-proxy": {<br>    "resolve_conflicts_on_update": "OVERWRITE"<br>  },<br>  "vpc-cni": {<br>    "resolve_conflicts_on_update": "OVERWRITE"<br>  }<br>}</pre> | no |
| <a name="input_authentication_mode"></a> [authentication\_mode](#input\_authentication\_mode) | Authentication mode for the cluster. API_AND_CONFIG_MAP allows both aws-auth ConfigMap and EKS access entries. API is the newer, recommended approach. | `string` | `"API_AND_CONFIG_MAP"` | no |
| <a name="input_access_entries"></a> [access\_entries](#input\_access\_entries) | Map of IAM principal ARNs to grant cluster access. Key is a friendly name, value includes the principal ARN and Kubernetes groups. Only used when authentication_mode includes API. | <pre>map(object({<br>    principal_arn = string<br>    type          = optional(string, "STANDARD")<br>    policy_associations = optional(map(object({<br>      policy_arn = string<br>      access_scope = object({<br>        type       = string<br>        namespaces = optional(list(string))<br>      })<br>    })), {})<br>  }))</pre> | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | Name of the EKS cluster |
| <a name="output_cluster_arn"></a> [cluster\_arn](#output\_cluster\_arn) | ARN of the EKS cluster |
| <a name="output_cluster_version"></a> [cluster\_version](#output\_cluster\_version) | Kubernetes version of the cluster |
| <a name="output_cluster_endpoint"></a> [cluster\_endpoint](#output\_cluster\_endpoint) | Endpoint URL for the EKS API server |
| <a name="output_cluster_certificate_authority_data"></a> [cluster\_certificate\_authority\_data](#output\_cluster\_certificate\_authority\_data) | Base64-encoded certificate data for the cluster CA. Used in kubeconfig. |
| <a name="output_cluster_platform_version"></a> [cluster\_platform\_version](#output\_cluster\_platform\_version) | Platform version of the EKS cluster (e.g., eks.1) |
| <a name="output_cluster_security_group_id"></a> [cluster\_security\_group\_id](#output\_cluster\_security\_group\_id) | ID of the additional cluster security group (custom rules) |
| <a name="output_cluster_primary_security_group_id"></a> [cluster\_primary\_security\_group\_id](#output\_cluster\_primary\_security\_group\_id) | ID of the EKS-managed cluster security group (auto-created by EKS, shared with nodes) |
| <a name="output_cluster_iam_role_arn"></a> [cluster\_iam\_role\_arn](#output\_cluster\_iam\_role\_arn) | ARN of the IAM role used by the EKS cluster |
| <a name="output_oidc_provider_arn"></a> [oidc\_provider\_arn](#output\_oidc\_provider\_arn) | ARN of the OIDC identity provider. Used to create IRSA trust policies. |
| <a name="output_oidc_provider_url"></a> [oidc\_provider\_url](#output\_oidc\_provider\_url) | URL of the OIDC identity provider (without https:// prefix). Used in IAM trust policy conditions. |
| <a name="output_kms_key_arn"></a> [kms\_key\_arn](#output\_kms\_key\_arn) | ARN of the KMS key used for secrets encryption. Null if encryption is disabled or a pre-existing key was provided. |
| <a name="output_cloudwatch_log_group_name"></a> [cloudwatch\_log\_group\_name](#output\_cloudwatch\_log\_group\_name) | Name of the CloudWatch Log Group for control plane logs |

<!-- END_TF_DOCS -->
