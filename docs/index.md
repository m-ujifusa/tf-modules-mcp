# Terraform Modules MCP Server

A multi-cloud MCP server that lets AI assistants discover, understand and generate Terraform
code from module catalogs across AWS, Azure and GCP.

## What it does
- **Discover modules**: list modules across all clouds with descriptions, dependencies and costs.
- **Understand wiring**: see how modules connect (for example VPC outputs feed EKS inputs).
- **Estimate costs**: per-module cost breakdowns by tier (dev, staging, prod).
- **Generate code**: ready-to-use `.tf` files for single modules or full stacks.

## Ownership
| | |
|---|---|
| Owning team | `platform-team` |
| System | `platform-tooling` |
| Lifecycle | `experimental` |
| Source | [m-ujifusa/tf-modules-mcp](https://github.com/m-ujifusa/tf-modules-mcp) |

Questions or changes: open an issue in the repo, or find the team's contacts on its
Backstage page.
