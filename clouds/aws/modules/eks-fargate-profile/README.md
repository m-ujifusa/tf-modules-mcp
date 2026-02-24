# EKS Fargate Profile

This module creates an EKS Fargate profile for running serverless Kubernetes pods. It provisions the necessary IAM role for pod execution and configures selectors to determine which pods run on Fargate based on namespace and labels.

Fargate eliminates the need to manage EC2 nodes by running each pod in its own isolated compute environment. Best suited for low-traffic services, batch jobs, system pods, and workloads where operational simplicity is prioritized over cost optimization.

<!-- BEGIN_TF_DOCS -->

## Cost Summary

Fargate pricing is per-pod based on vCPU and memory requested:
- vCPU: $0.04048/hr per vCPU (~$29.55/mo)
- Memory: $0.004445/hr per GB (~$3.24/mo)

Example monthly costs per pod (running 24/7):

| Pod Size (requests)    | vCPU Cost | Memory Cost | Total/pod/mo |
|------------------------|-----------|-------------|--------------|
| 0.25 vCPU / 0.5 GB     | $7.39     | $1.62       | ~$9/mo       |
| 0.5 vCPU / 1 GB        | $14.78    | $3.24       | ~$18/mo      |
| 1 vCPU / 2 GB          | $29.55    | $6.49       | ~$36/mo      |
| 2 vCPU / 4 GB          | $59.10    | $12.98      | ~$72/mo      |
| 4 vCPU / 8 GB          | $118.21   | $25.95      | ~$144/mo     |

Fargate is ~2-3x more expensive per vCPU-hour than equivalent EC2, but offers no node management overhead, no idle capacity waste, and no patching requirements.

## Usage

```hcl
module "fargate_coredns" {
  source = "../"

  name_prefix  = "myapp-prod"
  profile_name = "coredns"
  cluster_name = module.eks.cluster_name

  subnet_ids = module.vpc.private_subnet_ids

  selectors = [{
    namespace = "kube-system"
    labels = {
      "k8s-app" = "kube-dns"
    }
  }]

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
| profile_name | Name for the Fargate profile. Combined with name_prefix as '{name_prefix}-{profile_name}'. Use to describe the workload (e.g., 'coredns', 'monitoring'). | `string` | n/a | yes |
| cluster_name | Name of the EKS cluster to attach this Fargate profile to. | `string` | n/a | yes |
| subnet_ids | List of private subnet IDs for Fargate pods. Must be private subnets -- Fargate does not support public subnets. | `list(string)` | n/a | yes |
| selectors | List of Fargate profile selectors. Each selector matches pods by namespace (required) and optional labels. A pod runs on Fargate if it matches ANY selector. | `list(object({ namespace = string, labels = optional(map(string), {}) }))` | n/a | yes |
| tags | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| fargate_profile_name | Name of the Fargate profile |
| fargate_profile_arn | ARN of the Fargate profile |
| fargate_profile_status | Status of the Fargate profile |
| pod_execution_role_arn | ARN of the Fargate pod execution IAM role |
| pod_execution_role_name | Name of the Fargate pod execution IAM role |

<!-- END_TF_DOCS -->
