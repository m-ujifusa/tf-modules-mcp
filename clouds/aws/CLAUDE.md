# AWS Terraform Modules

Part of the `tf-platform` monorepo. Modules live at `clouds/aws/modules/`, stacks at `clouds/aws/stacks/`.

## Conventions

### Module Structure
```
clouds/aws/modules/<module-name>/
  main.tf          # Primary resource definitions
  variables.tf     # Input variables with descriptions and validation
  outputs.tf       # Output values
  versions.tf      # Required providers and terraform version constraints
  README.md        # Auto-generated or maintained documentation
  module.yaml      # MCP server metadata (optional)
  examples/
    main.tf        # All usage examples in one file, separated by config variant
```

### Terraform Standards
- **Terraform version**: >= 1.5.0
- **AWS provider version**: ~> 5.0
- Pin provider versions with `~>` pessimistic constraint
- Use `terraform fmt` formatting (canonical style)
- All variables must have `description` and `type`
- Use variable validation blocks where appropriate
- Prefer `locals` for computed values and DRY repeated expressions
- Tag all resources with a common tagging variable: `var.tags`
- Use `merge()` for combining default and user-supplied tags

### Naming Conventions
- Module directories: lowercase, hyphen-separated (e.g., `vpc`, `ecs-service`, `rds-postgres`)
- Use `name_prefix` (not `name`) for the resource naming variable — always used as a prefix
- Variable names: snake_case, descriptive (e.g., `enable_dns_hostnames`, not `dns`)
- Output names: snake_case, prefixed with resource context (e.g., `vpc_id`, `subnet_ids`)

### Argument Ordering
1. **Meta** — `source`, `version`, `count`, `for_each`, `depends_on`
2. **Identity** — name, core identifiers (e.g., `name`, `cidr_block`, `azs`)
3. **Core config** — the resource's primary shape
4. **Feature toggles** — behavioral flags grouped by feature
5. **Tags** — always last

### Security Posture
- Encryption on, logging on, public access off by default — all overridable via `enable_*` toggles
- Document security implications of disabling defaults in variable descriptions

### Cost Estimates
- Every module must include estimated monthly costs as a comment block at the top of `main.tf`
- Break down costs by resource and configuration option (e.g., multi-AZ vs single)

## Module Catalog

### Layer 1: Foundations
- `vpc` — Multi-AZ VPC with public/private/isolated subnets, NAT GWs, flow logs
- `vpc-endpoints` — Interface and gateway VPC endpoints for AWS services
- `transit-gateway` — TGW with route tables and attachments
- `route53-zone` — Public and private hosted zones
- `acm-certificate` — ACM cert with DNS validation via Route53
- `security-group` — Reusable SG with flexible ingress/egress rules
- `iam-role` — Assumable IAM role with managed + inline policies
- `kms-key` — Customer-managed KMS key with alias, rotation, and optional multi-region replica
- `secrets-manager` — Secrets Manager secret with optional initial value, rotation, and resource policy

### Layer 2: Data & Storage
- `s3-bucket` — Bucket with versioning, encryption, lifecycle, replication options
- `rds-postgres` — RDS PostgreSQL with Multi-AZ, backups, parameter groups
- `rds-mysql` — RDS MySQL variant
- `dynamodb-table` — DynamoDB with autoscaling, encryption, streams
- `elasticache-redis` — Redis cluster with replication and encryption
- `efs` — Elastic File System with mount targets, access points, lifecycle policies, and backup
- `opensearch` — OpenSearch domain with VPC, encryption, fine-grained access control, and log publishing
- `msk` — Managed Kafka cluster with IAM/TLS auth, encryption, Prometheus monitoring, and broker logging

### Layer 3: Compute
- `ecs-cluster` — ECS cluster (Fargate + EC2 capacity providers)
- `ecs-service` — ECS service + task def + ALB target group
- `ecr-repository` — ECR repo with lifecycle policies and scanning
- `eks-cluster` — EKS control plane with endpoint config, logging, encryption
- `eks-node-group` — Managed node groups with launch templates, scaling, taints/labels
- `eks-fargate-profile` — Fargate profiles with selectors and pod execution role
- `eks-irsa` — IAM Roles for Service Accounts (IRSA) / EKS Pod Identity
- `lambda-function` — Lambda with IAM role, VPC config, layers, log group
- `ec2-asg` — ASG with launch template, scaling policies, ALB integration
- `step-functions` — Step Functions state machine (STANDARD or EXPRESS) with IAM role and CloudWatch logging

### Layer 4: Networking & Ingress
- `alb` — Application Load Balancer with listeners, HTTPS redirect
- `api-gateway-rest` — REST API Gateway with stages, authorizers
- `api-gateway-http` — HTTP API Gateway (v2)
- `cloudfront-distribution` — CloudFront with S3 or ALB origin
- `waf` — WAFv2 Web ACL (REGIONAL or CLOUDFRONT) with managed rule groups, IP sets, and logging
- `cognito-user-pool` — Cognito User Pool with app clients, MFA, advanced security, and hosted UI domain

### Layer 5: Messaging & Events
- `sqs-queue` — SQS queue with DLQ, encryption, policies
- `sns-topic` — SNS topic with subscriptions
- `eventbridge-rule` — EventBridge rule with targets

### Layer 6: Observability
- `cloudwatch-alarms` — Metric alarms with SNS notifications
- `cloudwatch-log-group` — Log group with retention and encryption
- `backup` — AWS Backup vault and plan with tag-based/ARN selection, IAM role, and optional vault lock
- `cloudtrail` — CloudTrail trail with S3 delivery, KMS encryption, CloudWatch Logs, and data events

## Module Dependency Graph

```
vpc
├── vpc_id ─────────────────► eks-cluster.vpc_id
├── vpc_id ─────────────────► ec2-asg.vpc_id
├── private_subnet_ids ─────► eks-cluster.subnet_ids
├── private_subnet_ids ─────► eks-node-group.subnet_ids
├── private_subnet_ids ─────► eks-fargate-profile.subnet_ids
├── private_subnet_ids ─────► ec2-asg.subnet_ids (app servers)
├── private_subnet_ids ─────► lambda-function.vpc_config.subnet_ids
├── public_subnet_ids ──────► ec2-asg.subnet_ids (bastion)
└── db_subnet_group_name ───► (rds-postgres, rds-mysql -- future)

eks-cluster
├── cluster_name ───────────► eks-node-group.cluster_name
├── cluster_name ───────────► eks-fargate-profile.cluster_name
├── cluster_name ───────────► eks-irsa.cluster_name (pod identity mode)
├── cluster_version ────────► eks-node-group.cluster_version
├── oidc_provider_arn ──────► eks-irsa.oidc_provider_arn (IRSA mode)
└── oidc_provider_url ──────► eks-irsa.oidc_provider_url (IRSA mode)
```

### Wiring Quick Reference

| Consumer | Required Inputs | Source |
|----------|----------------|--------|
| `eks-cluster` | `vpc_id`, `subnet_ids` | `vpc` |
| `eks-node-group` | `cluster_name`, `subnet_ids` | `eks-cluster`, `vpc` |
| `eks-fargate-profile` | `cluster_name`, `subnet_ids` | `eks-cluster`, `vpc` |
| `eks-irsa` (IRSA) | `oidc_provider_arn`, `oidc_provider_url` | `eks-cluster` |
| `eks-irsa` (Pod ID) | `cluster_name` | `eks-cluster` |
| `ec2-asg` | `vpc_id`, `subnet_ids`, `ami_id` | `vpc` |
| `lambda-function` | `vpc_config` (optional) | `vpc` |

## module.yaml Example

```yaml
layer: 2
short_name: eks
dependencies: [vpc]
wiring:
  vpc:
    vpc_id: vpc_id
    private_subnet_ids: subnet_ids
identity_defaults:
  cluster_version: '"1.31"'
key_outputs: [cluster_name, cluster_endpoint]
```

## Composition Stacks

Full stack examples live in `clouds/aws/stacks/`:
- `stacks/eks-cluster/` — VPC → EKS → node groups → IRSA for common addons
- `stacks/web-app/` — VPC → EC2 ASG → ALB wiring pattern
