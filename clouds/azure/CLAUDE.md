# Azure Terraform Modules

Part of the `tf-platform` monorepo. Modules live at `clouds/azure/modules/`, stacks at `clouds/azure/stacks/`.

## Conventions

### Module Structure
```
clouds/azure/modules/<module-name>/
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
- **AzureRM provider version**: ~> 4.0
- Pin provider versions with `~>` pessimistic constraint
- Use `terraform fmt` formatting (canonical style)
- All variables must have `description` and `type`
- Use variable validation blocks where appropriate
- Prefer `locals` for computed values and DRY repeated expressions
- Tag all resources with a common tagging variable: `var.tags`
- Use `merge()` for combining default and user-supplied tags

### Naming Conventions
- Module directories: lowercase, hyphen-separated (e.g., `vnet`, `aks-cluster`, `sql-database`)
- Use `name_prefix` (not `name`) for the resource naming variable — always used as a prefix
- Variable names: snake_case, descriptive (e.g., `enable_private_endpoint`, not `private`)
- Output names: snake_case, prefixed with resource context (e.g., `vnet_id`, `subnet_ids`)

### Argument Ordering
1. **Meta** — `source`, `version`, `count`, `for_each`, `depends_on`
2. **Identity** — name, resource group, location, core identifiers
3. **Core config** — the resource's primary shape (e.g., subnets, VM size, SKU)
4. **Feature toggles** — behavioral flags grouped by feature
5. **Tags** — always last

### Azure-Specific Conventions
- Always require `resource_group_name` and `location` as variables
- Modules consume RG name/location, not create them
- Prefer managed identities over service principals
- Use Azure Private Endpoints where available
- Follow Azure naming conventions: lowercase, hyphens, with service abbreviation prefixes

### Security Posture
- Encryption on, diagnostics/logging on, public access off by default — all overridable
- Document security implications of disabling defaults in variable descriptions

### Cost Estimates
- Every module must include estimated monthly costs as a comment block at the top of `main.tf`
- Break down costs by resource and configuration option (e.g., zone-redundant vs single)

## Module Catalog

### Layer 1: Foundations
- `resource-group` — Resource group with consistent naming and tagging
- `vnet` — Virtual Network with subnets, NSGs, service endpoints
- `private-dns-zone` — Private DNS zones with VNet links
- `key-vault` — Key Vault with access policies and private endpoint
- `managed-identity` — User-assigned managed identity with optional role assignments
- `nat-gateway` — NAT Gateway with public IPs and subnet associations for outbound internet
- `bastion` — Azure Bastion host (Basic/Standard/Developer) for secure VM access
- `network-security-group` — NSG with security rules and subnet associations

### Layer 2: Data & Storage
- `storage-account` — Storage account with containers, lifecycle, private endpoints
- `sql-database` — Azure SQL with elastic pools, geo-replication, auditing
- `cosmos-db` — Cosmos DB with consistency levels, multi-region
- `redis-cache` — Azure Cache for Redis with clustering
- `postgresql-flexible` — PostgreSQL Flexible Server with VNet injection, HA, and read replicas
- `mysql-flexible` — MySQL Flexible Server with VNet injection, HA, and auto-grow storage

### Layer 3: Compute
- `aks-cluster` — AKS with node pools, RBAC, monitoring, workload identity
- `aks-node-pool` — Additional node pools for AKS
- `aks-workload-identity` — Workload identity federation for AKS
- `container-app` — Container Apps with ingress, scaling, Dapr
- `container-app-environment` — Shared Container Apps environment
- `container-registry` — ACR with geo-replication, scanning
- `function-app` — Function App with managed identity, VNet integration
- `vm-scale-set` — VMSS with autoscaling, extensions
- `app-service` — App Service Plan + Linux/Windows Web App with VNet integration and managed identity
- `cognitive-services` — Azure AI/Cognitive Services account (OpenAI, TextAnalytics, ComputerVision, Speech, etc.)

### Layer 4: Networking & Ingress
- `application-gateway` — App Gateway with WAF, SSL termination
- `front-door` — Azure Front Door with routing, caching
- `api-management` — APIM with policies, products
- `static-web-app` — Azure Static Web Apps (Free/Standard) with custom domains

### Layer 5: Observability & Messaging
- `log-analytics` — Log Analytics workspace with solutions
- `monitor-alerts` — Azure Monitor alert rules
- `service-bus` — Service Bus namespace with queues, topics, and subscriptions
- `event-hub` — Event Hubs namespace with event hubs, consumer groups, and authorization rules
- `event-grid` — Event Grid custom/system topics with event subscriptions

## Module Dependency Graph

```
vnet
├── vnet_id ──────────────────► aks-cluster.vnet_id
└── subnet_ids ───────────────► (list — not directly inferrable to scalar subnet_id inputs)

aks-cluster
├── cluster_id ───────────────► aks-node-pool.cluster_id
├── oidc_issuer_url ──────────► aks-workload-identity.oidc_issuer_url
└── kubelet_identity_id ──────► aks-workload-identity (optional)

container-app-environment
└── environment_id ───────────► container-app.environment_id
```

### Wiring Quick Reference

| Consumer | Required Inputs | Source |
|----------|----------------|--------|
| `aks-cluster` | `vnet_id`, `subnet_id` | `vnet` |
| `aks-node-pool` | `cluster_id` | `aks-cluster` |
| `aks-workload-identity` | `oidc_issuer_url` | `aks-cluster` |
| `container-app` | `environment_id` | `container-app-environment` |
| `function-app` | `subnet_id` (optional VNet) | `vnet` |
| `vm-scale-set` | `subnet_id` | `vnet` |

## module.yaml Example

```yaml
layer: 2
short_name: aks
dependencies: [vnet]
wiring:
  vnet:
    vnet_id: vnet_id
    subnet_id: private_subnet_ids  # scalar ← list; must be explicit YAML (inference plural guard blocks _ids → _id)
identity_defaults:
  kubernetes_version: '"1.31"'
key_outputs: [cluster_id, oidc_issuer_url]
```

**Note**: `vnet.private_subnet_ids` is a list; wiring to scalar `subnet_id` must be done in YAML (inference plural guard blocks `_ids` → `_id`). Use dot-notation for nested inputs: `network_profile.subnet_id` (YAML-only).
