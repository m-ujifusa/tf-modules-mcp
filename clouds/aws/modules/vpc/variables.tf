########################################
# General
########################################

variable "name_prefix" {
  description = "Prefix applied to all resource names (e.g., 'myapp-prod')"
  type        = string
}

variable "cidr_block" {
  description = "CIDR block for the VPC. Use /16 for large environments, /20-/21 for smaller ones."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "Must be a valid CIDR block (e.g., 10.0.0.0/16)."
  }
}

variable "azs" {
  description = "List of availability zones to use (e.g., ['us-east-1a', 'us-east-1b']). Controls how many AZs resources span."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 1 && length(var.azs) <= 3
    error_message = "Provide between 1 and 3 availability zones."
  }
}

########################################
# Subnets
########################################

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per AZ). Hosts internet-facing resources like ALBs and NAT Gateways."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) >= 1
    error_message = "At least one public subnet CIDR is required."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (one per AZ). Hosts application workloads with outbound internet via NAT."
  type        = list(string)
  default     = []
}

variable "database_subnet_cidrs" {
  description = "CIDR blocks for isolated database subnets (one per AZ). No internet access -- for RDS, ElastiCache, etc."
  type        = list(string)
  default     = []
}

variable "map_public_ip_on_launch" {
  description = "Auto-assign public IPs to instances in public subnets. Usually true for bastion hosts, false if using ALBs only."
  type        = bool
  default     = false
}

########################################
# NAT Gateway Configuration
########################################

# There are 4 NAT configurations controlled by these two variables:
#
# | enable_nat_gateway | single_nat_gateway | Result                  | Cost/mo (fixed) | Use case                                       |
# |--------------------|--------------------|-----------------------  |-----------------|------------------------------------------------|
# | false              | (ignored)          | No NAT                  | $0              | Testing, public-only workloads                 |
# | true               | true               | 1 NAT in first AZ       | ~$36            | Dev/staging, side projects, cost-conscious      |
# | true               | false              | 1 NAT per AZ (2 AZ)    | ~$72            | Small production, startups, most workloads      |
# | true               | false              | 1 NAT per AZ (3 AZ)    | ~$108           | Large company production, strict HA requirements|
#
# The number of NAT Gateways when single_nat_gateway=false is driven by the
# length of var.azs. Use 2 AZs for most production workloads. 3 AZs is only
# justified at scale where the cross-AZ failure domain matters.

variable "enable_nat_gateway" {
  description = "Create NAT Gateway(s) for private subnet internet access. Set false for public-only or isolated workloads."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway instead of one per AZ. Saves ~$36/mo per AZ but creates a single point of failure and incurs cross-AZ data transfer costs ($0.01/GB)."
  type        = bool
  default     = false
}

########################################
# DNS
########################################

variable "enable_dns_support" {
  description = "Enable DNS resolution in the VPC. Required for VPC endpoints and private hosted zones."
  type        = bool
  default     = true
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames in the VPC. Required for EKS, RDS public access, and VPC endpoints."
  type        = bool
  default     = true
}

########################################
# Flow Logs
########################################

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs for network traffic monitoring. Logs to CloudWatch by default."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "Number of days to retain flow logs in CloudWatch. Common values: 7 (dev), 30 (staging), 90 (production)."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.flow_log_retention_days)
    error_message = "Must be a valid CloudWatch Logs retention value."
  }
}

variable "flow_log_traffic_type" {
  description = "Type of traffic to log: ACCEPT, REJECT, or ALL."
  type        = string
  default     = "ALL"

  validation {
    condition     = contains(["ACCEPT", "REJECT", "ALL"], var.flow_log_traffic_type)
    error_message = "Must be ACCEPT, REJECT, or ALL."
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
