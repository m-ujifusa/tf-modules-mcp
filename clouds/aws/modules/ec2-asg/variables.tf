########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "asg_name" {
  description = "Name for the ASG. Combined with name_prefix as '{name_prefix}-{asg_name}'. Use to describe the workload (e.g., 'web', 'api', 'worker')."
  type        = string
  default     = "app"
}

########################################
# Networking
########################################

variable "vpc_id" {
  description = "ID of the VPC for security group creation."
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs to launch instances in. Use private subnets for app servers, public for bastion hosts."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 1
    error_message = "At least one subnet ID is required."
  }
}

########################################
# Instance Configuration
########################################
#
# Common instance types and approximate on-demand costs (us-east-1):
#
# | Type          | vCPU | Memory | On-Demand/mo | Spot/mo (est.) | Use Case                          |
# |---------------|------|--------|--------------|----------------|-----------------------------------|
# | t3.micro      | 2    | 1 GB   | ~$7.50       | ~$2-3          | Bastion, tiny services            |
# | t3.small      | 2    | 2 GB   | ~$15         | ~$5-6          | Light web apps, dev               |
# | t3.medium     | 2    | 4 GB   | ~$30         | ~$9-12         | Small web apps, staging           |
# | t3.large      | 2    | 8 GB   | ~$60         | ~$18-24        | Medium apps, small APIs           |
# | m5.large      | 2    | 8 GB   | ~$70         | ~$21-28        | General purpose production        |
# | m5.xlarge     | 4    | 16 GB  | ~$140        | ~$42-56        | Medium production workloads       |
# | c5.xlarge     | 4    | 8 GB   | ~$124        | ~$37-50        | CPU-intensive (builds, encoding)  |
# | r5.xlarge     | 4    | 32 GB  | ~$182        | ~$55-73        | Memory-intensive (caching, Java)  |
#

variable "instance_type" {
  description = "EC2 instance type for on-demand or single-type ASGs."
  type        = string
  default     = "t3.medium"
}

variable "ami_id" {
  description = "AMI ID for the launch template. Use `aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` to get the latest Amazon Linux 2023 AMI."
  type        = string
}

variable "key_name" {
  description = "Name of the EC2 key pair for SSH access. Leave null to disable SSH (use SSM Session Manager instead)."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Base64-encoded user data script. Use `filebase64(\"scripts/init.sh\")` or `base64encode(templatefile(\"scripts/init.sh\", { ... }))`."
  type        = string
  default     = null
}

########################################
# EBS
########################################

variable "root_volume_size_gb" {
  description = "Root EBS volume size in GB."
  type        = number
  default     = 20
}

variable "root_volume_type" {
  description = "Root EBS volume type. gp3 is recommended -- better performance than gp2 at the same price."
  type        = string
  default     = "gp3"

  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2"], var.root_volume_type)
    error_message = "Must be gp3, gp2, io1, or io2."
  }
}

variable "root_volume_encrypted" {
  description = "Encrypt the root EBS volume."
  type        = bool
  default     = true
}

########################################
# Security
########################################

variable "security_group_ids" {
  description = "List of additional security group IDs to attach. A default SG is always created; these are extras."
  type        = list(string)
  default     = []
}

variable "ingress_rules" {
  description = "Ingress rules for the default security group. Each rule allows traffic from a CIDR or security group."
  type = list(object({
    description              = string
    from_port                = number
    to_port                  = number
    protocol                 = string
    cidr_blocks              = optional(list(string), [])
    source_security_group_id = optional(string)
  }))
  default = []
}

########################################
# IAM
########################################

variable "instance_policy_arns" {
  description = "List of IAM policy ARNs to attach to the instance role. SSM managed instance core is always attached."
  type        = list(string)
  default     = []
}

########################################
# Capacity
########################################
#
# | capacity_strategy | Result                                                              |
# |-------------------|---------------------------------------------------------------------|
# | on-demand         | All instances are on-demand. Stable, predictable cost.              |
# | spot              | All instances are spot. ~60-70% cheaper, can be interrupted.        |
# | mixed             | Base on-demand + spot overflow. Balance cost and availability.       |
#

variable "capacity_strategy" {
  description = "Instance purchasing strategy: on-demand, spot, or mixed."
  type        = string
  default     = "on-demand"

  validation {
    condition     = contains(["on-demand", "spot", "mixed"], var.capacity_strategy)
    error_message = "Must be on-demand, spot, or mixed."
  }
}

variable "mixed_instances_override" {
  description = "Additional instance types for mixed instances policy. Improves spot availability. Only used when capacity_strategy is 'mixed'."
  type        = list(string)
  default     = []
}

variable "on_demand_base_capacity" {
  description = "Number of on-demand instances to keep as a baseline in mixed mode. Remaining capacity is fulfilled by spot."
  type        = number
  default     = 1
}

variable "on_demand_percentage_above_base" {
  description = "Percentage of instances above base capacity that should be on-demand (0-100). 0 = all spot above base, 100 = all on-demand above base."
  type        = number
  default     = 0

  validation {
    condition     = var.on_demand_percentage_above_base >= 0 && var.on_demand_percentage_above_base <= 100
    error_message = "Must be between 0 and 100."
  }
}

########################################
# Scaling
########################################

variable "desired_capacity" {
  description = "Desired number of instances."
  type        = number
  default     = 2
}

variable "min_size" {
  description = "Minimum number of instances."
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of instances."
  type        = number
  default     = 4
}

variable "health_check_type" {
  description = "Health check type: EC2 (instance status) or ELB (target group health). Use ELB when attached to an ALB."
  type        = string
  default     = "EC2"

  validation {
    condition     = contains(["EC2", "ELB"], var.health_check_type)
    error_message = "Must be EC2 or ELB."
  }
}

variable "health_check_grace_period" {
  description = "Seconds after instance launch before health checks start. Increase if your app takes a long time to boot."
  type        = number
  default     = 300
}

########################################
# Scaling Policies
########################################

variable "enable_target_tracking" {
  description = "Enable target tracking scaling policy based on average CPU utilization."
  type        = bool
  default     = true
}

variable "target_cpu_utilization" {
  description = "Target average CPU utilization (%) for the target tracking policy. ASG scales out above this, scales in below."
  type        = number
  default     = 60

  validation {
    condition     = var.target_cpu_utilization > 0 && var.target_cpu_utilization <= 100
    error_message = "Must be between 1 and 100."
  }
}

########################################
# ALB Integration
########################################

variable "target_group_arns" {
  description = "List of ALB/NLB target group ARNs to attach the ASG to. Instances are automatically registered/deregistered."
  type        = list(string)
  default     = []
}

########################################
# Instance Refresh
########################################

variable "instance_refresh_strategy" {
  description = "Strategy for rolling replacement of instances on launch template changes. 'Rolling' replaces instances gradually. Set null to disable."
  type        = string
  default     = "Rolling"

  validation {
    condition     = var.instance_refresh_strategy == null || var.instance_refresh_strategy == "Rolling"
    error_message = "Must be 'Rolling' or null."
  }
}

variable "instance_refresh_min_healthy" {
  description = "Minimum percentage of healthy instances during a rolling refresh."
  type        = number
  default     = 50

  validation {
    condition     = var.instance_refresh_min_healthy >= 0 && var.instance_refresh_min_healthy <= 100
    error_message = "Must be between 0 and 100."
  }
}

########################################
# Tags
########################################

variable "tags" {
  description = "Map of tags applied to all resources. Merged with name-based tags."
  type        = map(string)
  default     = {}
}
