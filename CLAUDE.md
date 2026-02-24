# tf-modules-mcp

Multi-cloud Terraform module catalog + MCP server in a single monorepo.

## Repo Structure

```
tf-modules-mcp/
├── clouds/
│   ├── aws/
│   │   ├── modules/     # AWS Terraform modules (each with main.tf, variables.tf, outputs.tf, module.yaml)
│   │   ├── stacks/      # AWS composition stacks
│   │   └── CLAUDE.md    # AWS-specific conventions
│   ├── azure/
│   │   ├── modules/     # Azure Terraform modules
│   │   ├── stacks/      # Azure composition stacks
│   │   └── CLAUDE.md    # Azure-specific conventions
│   └── gcp/
│       ├── modules/     # GCP Terraform modules (empty — not yet implemented)
│       ├── stacks/      # GCP composition stacks
│       └── CLAUDE.md    # GCP-specific conventions
└── src/
    └── tf_mcp/          # MCP server source (FastMCP, Python)
```

## MCP Server

**Source**: `src/tf_mcp/`

| File | Purpose |
|------|---------|
| `server.py` | FastMCP entry point — tools, resources, CLI args |
| `registry.py` | Auto-discovers `clouds/{cloud}/modules/` at startup |
| `parser.py` | Cloud-agnostic HCL parser (variables, outputs, costs) |
| `models.py` | Pydantic models (ModuleInfo, VariableInfo, etc.) |
| `codegen.py` | Multi-cloud Terraform code generation |
| `dependencies.py` | Dependency/wiring lookup; delegates to MetadataStore |
| `inference.py` | HCL-based wiring inference engine |
| `metadata.py` | MetadataStore — 3-tier resolution: YAML > HCL inference > legacy Python |
| `clouds/{aws,azure,gcp}.py` | Per-cloud static metadata (provider config, legacy fallback) |

### Running the server

```bash
uv run tf-mcp                              # stdio (default, Claude Code)
uv run tf-mcp --transport sse --port 8080  # SSE for multi-agent HTTP
uv run tf-mcp --transport streamable-http  # Streamable HTTP
```

### Dev: override module paths

```bash
TF_MODULES_AWS_DIR=/path/to/aws/modules \
TF_MODULES_AZURE_DIR=/path/to/azure/modules \
uv run tf-mcp
```

### Dev: test components directly

```bash
uv run python -c "
from tf_mcp.registry import ModuleRegistry
from tf_mcp.metadata import MetadataStore
r = ModuleRegistry()
store = MetadataStore(r)
print(r.list_all())
"
```

### Install deps

```bash
uv sync
```

## MCP Tools Reference

| Tool | Description |
|------|-------------|
| `list_modules` | List all modules across clouds (optional `cloud` filter) |
| `get_module_details` | Variables, outputs, cost estimate for a module |
| `get_module_dependencies` | Dependency graph and wiring map for a module |
| `estimate_costs` | Per-module monthly cost by tier; returns numeric `monthly_usd` + breakdown |
| `estimate_stack_costs` | Total monthly cost for a full stack with auto-resolved deps; returns grand total |
| `compare_tier_costs` | Side-by-side dev/staging/prod cost comparison for a set of modules |
| `generate_module_code` | Generate single-module `.tf` file; optional `output_dir` writes to disk |
| `generate_stack_code` | Generate multi-module stack with auto-wired inputs; optional `output_dir` |
| `get_module_readme` | README.md content for a module (resource-mirror tool) |
| `get_module_examples` | examples/main.tf content for a module (resource-mirror tool) |
| `get_dependency_graph` | Text dependency graph for a cloud (resource-mirror tool) |
| `get_conventions` | Terraform conventions for this catalog (resource-mirror tool) |
| `terraform_init` | Run `terraform init` in a directory |
| `terraform_plan` | Run `terraform plan`; optional `var_file` |
| `terraform_apply` | Run `terraform apply`; requires `auto_approve=True` |
| `terraform_output` | Run `terraform output -json` |

## Module Conventions (all clouds)

- **Structure**: `modules/<name>/` with `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`, `examples/main.tf`
- **Terraform version**: >= 1.5.0
- **Naming**: `name_prefix` variable, snake_case variables/outputs, hyphen-separated dirs
- **Argument order**: meta → identity → core config → feature toggles → tags/labels
- **Security defaults**: encryption on, logging on, public access off — all overridable via `enable_*` toggles
- **Cost comments**: block at top of `main.tf` with per-resource breakdown

## module.yaml Metadata

Place `module.yaml` alongside `main.tf` in each module directory. All fields are optional — missing fields fall back to HCL inference, then legacy Python dicts.

```yaml
layer: 2                              # 1=foundations, higher layers depend on lower
short_name: eks                       # Short display name
dependencies: [vpc]                   # Direct module dependencies
wiring:
  vpc:                                # Source module name
    vpc_id: vpc_id                    # target_input: source_output
    private_subnet_ids: subnet_ids
identity_defaults:
  cluster_version: '"1.31"'          # HCL literals — strings need inner quotes
key_outputs: [cluster_name, cluster_endpoint]
cost:
  free: false                         # true for zero-cost modules (iam-role, security-group, etc.)
  notes: "Node costs separate"        # optional clarifying note
  tiers:
    dev:
      monthly_usd: 78
      breakdown:
        - label: "EKS control plane"
          monthly_usd: 73
        - label: "CloudWatch logs (minimal)"
          monthly_usd: 5
    staging:
      monthly_usd: 100
      breakdown:
        - label: "EKS control plane"
          monthly_usd: 73
        - label: "CloudWatch logs"
          monthly_usd: 25
        - label: "KMS encryption"
          monthly_usd: 1
    prod:
      monthly_usd: 175
      breakdown:
        - label: "EKS control plane"
          monthly_usd: 73
        - label: "CloudWatch logs (all types)"
          monthly_usd: 100
        - label: "KMS encryption"
          monthly_usd: 1
```

**Notes**:
- `identity_defaults` values are HCL literals — strings require inner quotes: `'"value"'`
- Use dot-notation for nested inputs: `vpc_config.subnet_ids` (YAML-only; inference can't derive nested paths)
- Inference plural guard: `_ids` output won't auto-wire to `_id` variable — use explicit YAML wiring
- Provider config always comes from `src/tf_mcp/clouds/*.py`, never from `module.yaml`

## Metadata Resolution Flow

```
registry.py discovers clouds/{cloud}/modules/ at startup
    ↓
metadata.py MetadataStore:
    1. Loads module.yaml from each module's path (YAML wins)
    2. Runs HCL inference (inference.py) — matches outputs to variable names
    3. Falls back to legacy Python dicts in clouds/{aws,azure,gcp}.py
    ↓
dependencies.py delegates to MetadataStore
    ↓
codegen.py uses dependency/wiring info for code generation
```

## Adding a New Module

1. Create `clouds/{cloud}/modules/<name>/` with `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`
2. Add `module.yaml` (optional but recommended for accurate wiring)
3. The MCP server picks it up automatically on next start — no code changes needed

## Common Pitfalls

- `python-hcl2` strips comments — cost blocks are parsed via regex on raw file text
- hcl2 returns types as nested lists: `['list', 'string']` → convert to `list(string)` in `parser.py`
- Stack-level vars (`name_prefix`, `tags`, `labels`, `environment`, `resource_group_name`, `location`, `region`, `project_id`) are skipped during inference
- Plural guard: `_ids` output won't auto-wire to `_id` variable

## Per-Cloud Details

See `clouds/{aws,azure,gcp}/CLAUDE.md` for cloud-specific conventions, module catalogs, and dependency graphs.
