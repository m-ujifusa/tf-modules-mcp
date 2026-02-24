# EC2 Auto Scaling Group

This module creates an EC2 Auto Scaling Group with a launch template, IAM instance profile, and security group. It supports multiple capacity strategies including on-demand, spot, and mixed instance purchasing for cost optimization.

Features include target tracking scaling policies, instance refresh for zero-downtime deployments, ALB/NLB integration, SSM Session Manager access, and IMDSv2 enforcement. Ideal for web applications, API servers, bastion hosts, and background worker pools.

<!-- BEGIN_TF_DOCS -->

## Cost Summary

Costs are dominated by EC2 instances. Total = (instance cost) x (instance count).

Example monthly costs for a 2-instance ASG:

| Instance   | Strategy  | Per Instance | 2 Instances | Use Case                     |
|------------|-----------|--------------|-------------|------------------------------|
| t3.micro   | On-Demand | $7.50        | $15         | Bastion, tiny services       |
| t3.medium  | On-Demand | $30          | $60         | Small web apps, staging      |
| t3.medium  | Spot      | $9-12        | $18-24      | Dev, fault-tolerant          |
| m5.large   | On-Demand | $70          | $140        | General purpose production   |
| m5.large   | Mixed*    | ~$50 avg     | ~$100       | 1 on-demand base + spot      |
| c5.xlarge  | On-Demand | $124         | $248        | CPU-heavy (builds, encoding) |

*Mixed: 1 on-demand ($70) + 1 spot (~$28) = ~$98 for 2 instances

EBS storage: ~$0.08/GB/mo (gp3). 20 GB default = $1.60/instance. ASG, launch templates, scaling policies are free.

## Usage

```hcl
# Web App (On-Demand) -- ~$62/mo (2x t3.medium)
module "web_on_demand" {
  source = "../"

  name_prefix = "myapp-staging"
  asg_name    = "web"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  ami_id        = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.medium"
  user_data     = filebase64("scripts/web-init.sh")

  root_volume_size_gb = 30

  capacity_strategy = "on-demand"
  desired_capacity  = 2
  min_size          = 2
  max_size          = 4

  health_check_type         = "ELB"
  health_check_grace_period = 300

  target_group_arns      = [module.alb.target_group_arn]
  target_cpu_utilization = 65

  ingress_rules = [{
    description              = "HTTP from ALB"
    from_port                = 8080
    to_port                  = 8080
    protocol                 = "tcp"
    source_security_group_id = module.alb.security_group_id
  }]

  tags = {
    Environment = "staging"
    Role        = "web"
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
| asg_name | Name for the ASG. Combined with name_prefix as '{name_prefix}-{asg_name}'. Use to describe the workload (e.g., 'web', 'api', 'worker'). | `string` | `"app"` | no |
| vpc_id | ID of the VPC for security group creation. | `string` | n/a | yes |
| subnet_ids | List of subnet IDs to launch instances in. Use private subnets for app servers, public for bastion hosts. | `list(string)` | n/a | yes |
| instance_type | EC2 instance type for on-demand or single-type ASGs. | `string` | `"t3.medium"` | no |
| ami_id | AMI ID for the launch template. Use `aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` to get the latest Amazon Linux 2023 AMI. | `string` | n/a | yes |
| key_name | Name of the EC2 key pair for SSH access. Leave null to disable SSH (use SSM Session Manager instead). | `string` | `null` | no |
| user_data | Base64-encoded user data script. Use `filebase64("scripts/init.sh")` or `base64encode(templatefile("scripts/init.sh", { ... }))`. | `string` | `null` | no |
| root_volume_size_gb | Root EBS volume size in GB. | `number` | `20` | no |
| root_volume_type | Root EBS volume type. gp3 is recommended -- better performance than gp2 at the same price. | `string` | `"gp3"` | no |
| root_volume_encrypted | Encrypt the root EBS volume. | `bool` | `true` | no |
| security_group_ids | List of additional security group IDs to attach. A default SG is always created; these are extras. | `list(string)` | `[]` | no |
| ingress_rules | Ingress rules for the default security group. Each rule allows traffic from a CIDR or security group. | `list(object({ description = string, from_port = number, to_port = number, protocol = string, cidr_blocks = optional(list(string), []), source_security_group_id = optional(string) }))` | `[]` | no |
| instance_policy_arns | List of IAM policy ARNs to attach to the instance role. SSM managed instance core is always attached. | `list(string)` | `[]` | no |
| capacity_strategy | Instance purchasing strategy: on-demand, spot, or mixed. | `string` | `"on-demand"` | no |
| mixed_instances_override | Additional instance types for mixed instances policy. Improves spot availability. Only used when capacity_strategy is 'mixed'. | `list(string)` | `[]` | no |
| on_demand_base_capacity | Number of on-demand instances to keep as a baseline in mixed mode. Remaining capacity is fulfilled by spot. | `number` | `1` | no |
| on_demand_percentage_above_base | Percentage of instances above base capacity that should be on-demand (0-100). 0 = all spot above base, 100 = all on-demand above base. | `number` | `0` | no |
| desired_capacity | Desired number of instances. | `number` | `2` | no |
| min_size | Minimum number of instances. | `number` | `1` | no |
| max_size | Maximum number of instances. | `number` | `4` | no |
| health_check_type | Health check type: EC2 (instance status) or ELB (target group health). Use ELB when attached to an ALB. | `string` | `"EC2"` | no |
| health_check_grace_period | Seconds after instance launch before health checks start. Increase if your app takes a long time to boot. | `number` | `300` | no |
| enable_target_tracking | Enable target tracking scaling policy based on average CPU utilization. | `bool` | `true` | no |
| target_cpu_utilization | Target average CPU utilization (%) for the target tracking policy. ASG scales out above this, scales in below. | `number` | `60` | no |
| target_group_arns | List of ALB/NLB target group ARNs to attach the ASG to. Instances are automatically registered/deregistered. | `list(string)` | `[]` | no |
| instance_refresh_strategy | Strategy for rolling replacement of instances on launch template changes. 'Rolling' replaces instances gradually. Set null to disable. | `string` | `"Rolling"` | no |
| instance_refresh_min_healthy | Minimum percentage of healthy instances during a rolling refresh. | `number` | `50` | no |
| tags | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| asg_name | Name of the Auto Scaling Group |
| asg_arn | ARN of the Auto Scaling Group |
| launch_template_id | ID of the launch template |
| launch_template_latest_version | Latest version of the launch template |
| security_group_id | ID of the instance security group. Use to create ingress rules from other resources (e.g., ALB). |
| instance_role_arn | ARN of the instance IAM role. Use for attaching additional policies. |
| instance_role_name | Name of the instance IAM role. |
| instance_profile_arn | ARN of the instance profile. |

<!-- END_TF_DOCS -->
