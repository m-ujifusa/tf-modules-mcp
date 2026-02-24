# EKS Node Group Module

<!-- BEGIN_TF_DOCS -->

## Overview

This module creates a managed AWS EKS node group with a dedicated IAM role, launch template, and automatic scaling configuration. It provides a production-ready foundation for Kubernetes worker nodes with configurable instance types, capacity settings, and Kubernetes labels/taints for workload isolation.

## Cost Summary

Node costs are dominated by EC2 instances. Total cost = (instance cost) × (node count).

**Example monthly costs for a 2-node group:**

| Instance Type | Capacity | Per Node | 2 Nodes | Use Case                    |
|---|---|---|---|---|
| t3.medium     | On-Demand | $30      | $60     | Dev, light workloads        |
| t3.medium     | Spot      | $9–12    | $18–24  | Dev with cost savings       |
| m5.large      | On-Demand | $70      | $140    | General purpose production  |
| m5.large      | Spot      | $21–28   | $42–56  | Fault-tolerant prod workers |
| m5.xlarge     | On-Demand | $140     | $280    | Medium production           |
| m5.xlarge     | Spot      | $42–56   | $84–112 | Batch, CI/CD runners        |

EBS storage costs ~$0.08/GB/month (gp3). 20 GB default = $1.60/node/month. Actual cost depends on workload demand and scaling.

## Usage Example

```hcl
module "eks_node_group_prod" {
  source = "./modules/eks-node-group"

  name_prefix     = "myapp-prod"
  node_group_name = "general"
  cluster_name    = "myapp-prod-eks"
  cluster_version = "1.28"

  subnet_ids = [
    "subnet-0123456789abcdef0",
    "subnet-0123456789abcdef1",
  ]

  instance_types = ["m5.large", "m5.xlarge"]
  capacity_type  = "ON_DEMAND"
  ami_type       = "AL2023_x86_64_STANDARD"
  disk_size_gb   = 50

  desired_size   = 3
  min_size       = 2
  max_size       = 10
  max_unavailable = 1

  labels = {
    workload = "general"
    team     = "platform"
  }

  taints = []

  tags = {
    Environment = "production"
    Project     = "myapp"
  }
}
```

## Requirements

| Name | Version |
|---|---|
| terraform | >= 1.5.0 |
| aws | ~> 5.0 |

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| name_prefix | Prefix applied to all resource names (e.g., 'myapp-prod') | `string` | | yes |
| cluster_name | Name of the EKS cluster to attach this node group to. | `string` | | yes |
| subnet_ids | List of subnet IDs to launch nodes in. Use private subnets for production workloads. | `list(string)` | | yes |
| node_group_name | Name for the node group. Combined with name_prefix as '{name_prefix}-{node_group_name}'. Use to distinguish groups like 'general', 'gpu', 'spot'. | `string` | `"general"` | no |
| cluster_version | Kubernetes version for the node group AMI. Should match or be within one minor version of the cluster. If null, uses the cluster's current version. | `string` | `null` | no |
| instance_types | List of EC2 instance types for the node group. Multiple types improve spot availability and scheduling flexibility. First type is preferred. | `list(string)` | `["t3.medium"]` | no |
| capacity_type | Capacity type: ON_DEMAND for stable workloads, SPOT for cost savings (~60-70% cheaper) on fault-tolerant workloads. Spot nodes can be reclaimed with 2 min warning. | `string` | `"ON_DEMAND"` | no |
| ami_type | AMI type for the nodes. AL2023_x86_64_STANDARD is the latest Amazon Linux 2023 EKS-optimized AMI. Use BOTTLEROCKET_x86_64 for a minimal, security-focused OS. | `string` | `"AL2023_x86_64_STANDARD"` | no |
| disk_size_gb | Root EBS volume size in GB. 20 GB is fine for most workloads. Increase for image-heavy or logging-intensive nodes. | `number` | `20` | no |
| desired_size | Desired number of nodes. Must be between min_size and max_size. | `number` | `2` | no |
| min_size | Minimum number of nodes. Set to 0 to allow scaling to zero (e.g., spot groups, off-hours). | `number` | `1` | no |
| max_size | Maximum number of nodes. Set based on your expected peak + headroom for rolling updates. | `number` | `5` | no |
| max_unavailable | Maximum number of nodes unavailable during a rolling update. Higher values = faster updates but less capacity during rollout. | `number` | `1` | no |
| labels | Kubernetes labels applied to all nodes in this group. Use for node selectors and affinity rules (e.g., {'workload' = 'general', 'team' = 'platform'}). | `map(string)` | `{}` | no |
| taints | Kubernetes taints applied to nodes. Use to repel pods that don't tolerate the taint (e.g., dedicated GPU nodes, spot-only groups). | `list(object({key = string, value = optional(string), effect = string}))` | `[]` | no |
| tags | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|---|---|
| node_group_name | Name of the EKS managed node group |
| node_group_arn | ARN of the EKS managed node group |
| node_group_status | Status of the node group |
| autoscaling_group_names | Names of the underlying Auto Scaling Groups. Useful for Cluster Autoscaler discovery tags. |
| node_role_arn | ARN of the IAM role used by the nodes. Use for additional policy attachments (e.g., S3 access, CloudWatch agent). |
| node_role_name | Name of the IAM role used by the nodes. |
| launch_template_id | ID of the launch template |
| launch_template_latest_version | Latest version of the launch template |

<!-- END_TF_DOCS -->
