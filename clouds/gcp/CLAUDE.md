# GCP Terraform Modules

Part of the `tf-platform` monorepo. Modules live at `clouds/gcp/modules/`, stacks at `clouds/gcp/stacks/`.

**Status**: No modules implemented yet — `modules/` and `stacks/` are empty scaffolding. When adding the first module, follow all conventions below and create a `module.yaml`.

## Conventions

### Module Structure
```
clouds/gcp/modules/<module-name>/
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
- **Google provider version**: ~> 5.0
- Pin provider versions with `~>` pessimistic constraint
- Use `terraform fmt` formatting (canonical style)
- All variables must have `description` and `type`
- Use variable validation blocks where appropriate
- Prefer `locals` for computed values and DRY repeated expressions
- Label all resources with a common labels variable: `var.labels`
- Use `merge()` for combining default and user-supplied labels

### Naming Conventions
- Module directories: lowercase, hyphen-separated (e.g., `vpc-network`, `gke-cluster`, `cloud-sql`)
- Use `name_prefix` (not `name`) for the resource naming variable — always used as a prefix
- Variable names: snake_case, descriptive (e.g., `enable_private_nodes`, not `private`)
- Output names: snake_case, prefixed with resource context (e.g., `network_id`, `subnet_ids`)

### Argument Ordering
1. **Meta** — `source`, `version`, `count`, `for_each`, `depends_on`
2. **Identity** — name, project, region, core identifiers
3. **Core config** — the resource's primary shape
4. **Feature toggles** — behavioral flags grouped by feature
5. **Labels** — always last

### GCP-Specific Conventions
- Always require `project_id` and `region` as variables
- Use Workload Identity Federation over service account keys
- Prefer Private Google Access and VPC Service Controls where available
- Follow GCP naming conventions: lowercase, hyphens, project-scoped
- Use GCP labels (not tags — GCP tags are for firewall rules)

### Security Posture
- CMEK available, Cloud Audit Logging on, public access off by default — all overridable
- Document security implications of disabling defaults in variable descriptions

### Cost Estimates
- Every module must include estimated monthly costs as a comment block at the top of `main.tf`
- Break down costs by resource and configuration option (e.g., regional vs zonal)

## Planned Module Catalog

### Layer 1: Foundations
- `vpc-network` — VPC with subnets, firewall rules, Cloud NAT, flow logs
- `cloud-dns` — Cloud DNS managed zones (public and private)
- `service-account` — Service accounts with IAM bindings
- `kms-keyring` — Cloud KMS keyring and crypto keys

### Layer 2: Data & Storage
- `gcs-bucket` — Cloud Storage bucket with lifecycle, versioning, IAM
- `cloud-sql` — Cloud SQL (PostgreSQL/MySQL) with HA, backups, private IP
- `firestore` — Firestore database with indexes and security rules
- `memorystore-redis` — Memorystore for Redis with HA

### Layer 3: Compute
- `gke-cluster` — GKE with node pools, Workload Identity, monitoring
- `cloud-run` — Cloud Run service with IAM, custom domains
- `artifact-registry` — Artifact Registry with cleanup policies
- `cloud-function` — Cloud Functions (2nd gen) with triggers, VPC connector
- `compute-instance-group` — Managed instance group with autoscaler

### Layer 4: Networking & Ingress
- `load-balancer` — External/internal HTTP(S) load balancer
- `cloud-armor` — Cloud Armor security policies
- `api-gateway` — API Gateway with OpenAPI spec

### Layer 5: Messaging & Events
- `pubsub-topic` — Pub/Sub topic with subscriptions, DLQ
- `cloud-scheduler` — Cloud Scheduler jobs
- `eventarc-trigger` — Eventarc triggers

### Layer 6: Observability
- `log-sink` — Cloud Logging export sinks
- `monitoring-alerts` — Cloud Monitoring alerting policies

## module.yaml Example (for when modules are added)

```yaml
layer: 2
short_name: gke
dependencies: [vpc-network]
wiring:
  vpc-network:
    network: network_id
    subnetwork: subnet_id
identity_defaults:
  kubernetes_version: '"1.31"'
  region: '"us-central1"'
key_outputs: [cluster_name, cluster_endpoint]
```

**Note**: Provider config (`project_id`, provider block) always comes from `src/tf_mcp/clouds/gcp.py`, not `module.yaml`.
