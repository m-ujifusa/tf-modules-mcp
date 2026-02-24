<!-- BEGIN_TF_DOCS -->

# VPC Module

This module provides a production-ready AWS VPC with configurable public, private, and database subnets across multiple availability zones. It includes automatic NAT Gateway provisioning with three cost-optimized deployment strategies, VPC Flow Logs for network monitoring, and a locked-down default security group. The module supports DNS resolution, EKS tagging, and RDS database subnet groups.

## Cost Summary

The module's pricing depends on NAT Gateway configuration:

- **No NAT**: $0/mo (testing, public-only workloads)
- **Single NAT**: ~$36/mo fixed (dev/staging, cost-conscious deployments)
- **2-AZ NAT**: ~$72/mo fixed (small production, startups, most workloads)
- **3-AZ NAT**: ~$108/mo fixed (large enterprise, strict HA requirements)

Additional costs: NAT data processing ($0.045/GB), cross-AZ transfer ($0.01/GB with single NAT), VPC Flow Logs ingestion (~$0.50/GB), and Flow Logs storage (~$0.03/GB/mo).

## Usage

### Multi NAT, 2 AZ (Recommended for Production)

```hcl
module "vpc_prod_2az" {
  source = "../"

  name_prefix = "myapp-prod"
  cidr_block  = "10.2.0.0/16"
  azs         = ["us-east-1a", "us-east-1b"]

  public_subnet_cidrs   = ["10.2.1.0/24", "10.2.2.0/24"]
  private_subnet_cidrs  = ["10.2.10.0/24", "10.2.11.0/24"]
  database_subnet_cidrs = ["10.2.20.0/24", "10.2.21.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false

  enable_flow_logs        = true
  flow_log_retention_days = 90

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
| azs | List of availability zones to use (e.g., ['us-east-1a', 'us-east-1b']). Controls how many AZs resources span. | `list(string)` | n/a | yes |
| cidr_block | CIDR block for the VPC. Use /16 for large environments, /20-/21 for smaller ones. | `string` | `"10.0.0.0/16"` | no |
| database_subnet_cidrs | CIDR blocks for isolated database subnets (one per AZ). No internet access -- for RDS, ElastiCache, etc. | `list(string)` | `[]` | no |
| enable_dns_hostnames | Enable DNS hostnames in the VPC. Required for EKS, RDS public access, and VPC endpoints. | `bool` | `true` | no |
| enable_dns_support | Enable DNS resolution in the VPC. Required for VPC endpoints and private hosted zones. | `bool` | `true` | no |
| enable_flow_logs | Enable VPC Flow Logs for network traffic monitoring. Logs to CloudWatch by default. | `bool` | `true` | no |
| enable_nat_gateway | Create NAT Gateway(s) for private subnet internet access. Set false for public-only or isolated workloads. | `bool` | `true` | no |
| flow_log_retention_days | Number of days to retain flow logs in CloudWatch. Common values: 7 (dev), 30 (staging), 90 (production). | `number` | `30` | no |
| flow_log_traffic_type | Type of traffic to log: ACCEPT, REJECT, or ALL. | `string` | `"ALL"` | no |
| map_public_ip_on_launch | Auto-assign public IPs to instances in public subnets. Usually true for bastion hosts, false if using ALBs only. | `bool` | `false` | no |
| name_prefix | Prefix applied to all resource names (e.g., 'myapp-prod') | `string` | n/a | yes |
| private_subnet_cidrs | CIDR blocks for private subnets (one per AZ). Hosts application workloads with outbound internet via NAT. | `list(string)` | `[]` | no |
| public_subnet_cidrs | CIDR blocks for public subnets (one per AZ). Hosts internet-facing resources like ALBs and NAT Gateways. | `list(string)` | n/a | yes |
| single_nat_gateway | Use a single NAT Gateway instead of one per AZ. Saves ~$36/mo per AZ but creates a single point of failure and incurs cross-AZ data transfer costs ($0.01/GB). | `bool` | `false` | no |
| tags | Map of tags applied to all resources. Merged with name-based tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| azs | List of availability zones used |
| database_route_table_id | ID of the database route table. Null if no database subnets. |
| database_subnet_cidrs | List of database subnet CIDR blocks |
| database_subnet_ids | List of database (isolated) subnet IDs |
| db_subnet_group_name | Name of the DB subnet group (for RDS/ElastiCache). Null if no database subnets. |
| flow_log_cloudwatch_log_group | Name of the CloudWatch Log Group for flow logs. Null if disabled. |
| flow_log_id | ID of the VPC Flow Log. Null if flow logs are disabled. |
| internet_gateway_id | ID of the Internet Gateway |
| nat_gateway_ids | List of NAT Gateway IDs |
| nat_public_ips | List of NAT Gateway public Elastic IP addresses |
| private_route_table_ids | List of private route table IDs (one if single NAT, one per AZ otherwise) |
| private_subnet_cidrs | List of private subnet CIDR blocks |
| private_subnet_ids | List of private subnet IDs |
| public_route_table_id | ID of the public route table |
| public_subnet_cidrs | List of public subnet CIDR blocks |
| public_subnet_ids | List of public subnet IDs |
| vpc_cidr_block | CIDR block of the VPC |
| vpc_id | ID of the VPC |

<!-- END_TF_DOCS -->
