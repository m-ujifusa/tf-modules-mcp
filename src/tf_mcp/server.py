"""FastMCP server for multi-cloud Terraform module catalogs.

Provides tools and resources for discovering modules, understanding
costs/dependencies, and generating ready-to-use Terraform code
across AWS, Azure, and GCP.
"""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

from fastmcp import FastMCP

from tf_mcp.codegen import generate_single_module, generate_stack
from tf_mcp.dependencies import (
    init_metadata,
    get_dependency_graph_text,
    get_dependents,
    get_direct_dependencies,
    get_module_dependency_info,
    get_module_descriptions,
    resolve_transitive_dependencies,
)
from tf_mcp.metadata import MetadataStore
from tf_mcp.models import CostRequest, StackModuleRequest
from tf_mcp.registry import ModuleRegistry

mcp = FastMCP("Terraform Modules")

registry = ModuleRegistry()
_metadata_store = MetadataStore(registry)
init_metadata(_metadata_store)


# ============================================================
# Tools
# ============================================================


@mcp.tool
def list_modules(cloud: str | None = None) -> str:
    """List available Terraform modules.

    Args:
        cloud: Filter by cloud provider (aws, azure, gcp). Lists all if omitted.
    """
    clouds = [cloud] if cloud else registry.clouds
    results = []
    for c in clouds:
        descriptions = get_module_descriptions(c)
        for name in registry.list_names(c):
            module = registry.get(c, name)
            if not module:
                continue
            deps = get_direct_dependencies(c, name)
            cost = module.cost_estimate
            results.append(
                {
                    "cloud": c,
                    "name": name,
                    "description": descriptions.get(name, module.description),
                    "dependencies": deps,
                    "free": cost.free,
                    "monthly_usd_dev": cost.tiers["dev"].monthly_usd if "dev" in cost.tiers else None,
                    "monthly_usd_prod": cost.tiers["prod"].monthly_usd if "prod" in cost.tiers else None,
                    "cost_notes": cost.notes or None,
                    "cost_summary": cost.raw_text[:200] if cost.raw_text and not cost.tiers else None,
                }
            )
    return json.dumps(results, indent=2)


@mcp.tool
def get_module_details(cloud: str, module_name: str) -> str:
    """Get full details for a specific module.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        module_name: Name of the module (e.g., 'vpc', 'eks-cluster', 'vnet').
    """
    module = registry.get(cloud, module_name)
    if not module:
        available = ", ".join(registry.list_names(cloud))
        return json.dumps({"error": f"Module '{module_name}' not found in {cloud}. Available: {available}"})

    descriptions = get_module_descriptions(cloud)
    return json.dumps(
        {
            "cloud": cloud,
            "name": module.name,
            "description": descriptions.get(module.name, module.description),
            "variables": [v.model_dump() for v in module.variables],
            "outputs": [o.model_dump() for o in module.outputs],
            "cost_estimate": module.cost_estimate.model_dump(),
            "examples": module.examples[:3000] if module.examples else None,
        },
        indent=2,
    )


@mcp.tool
def get_module_dependencies(cloud: str, module_name: str) -> str:
    """Show dependency relationships and wiring for a module.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        module_name: Name of the module (e.g., 'eks-cluster').
    """
    module = registry.get(cloud, module_name)
    if not module:
        available = ", ".join(registry.list_names(cloud))
        return json.dumps({"error": f"Module '{module_name}' not found in {cloud}. Available: {available}"})

    direct_deps = get_direct_dependencies(cloud, module_name)
    all_deps = resolve_transitive_dependencies(cloud, [module_name])
    all_deps = [d for d in all_deps if d != module_name]

    dependents = get_dependents(cloud, module_name)

    dep_info = get_module_dependency_info(cloud, module_name)
    wiring = []
    for dep in dep_info:
        for w in dep.wiring:
            wiring.append(
                {
                    "from": f"module.{dep.source}.{w.source_output}",
                    "to": w.target_input,
                    "source_module": dep.source,
                }
            )

    return json.dumps(
        {
            "cloud": cloud,
            "module": module_name,
            "direct_dependencies": direct_deps,
            "transitive_dependencies": all_deps,
            "dependents": dependents,
            "wiring": wiring,
        },
        indent=2,
    )


@mcp.tool
def estimate_costs(cloud: str, modules: list[dict[str, str]]) -> str:
    """Estimate monthly costs for a set of modules.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        modules: List of {name, tier} where tier is dev/staging/prod.
    """
    requests = [CostRequest(**m) for m in modules]
    results = []
    for req in requests:
        module = registry.get(cloud, req.name)
        if not module:
            results.append({"name": req.name, "error": "Module not found"})
            continue

        cost = module.cost_estimate
        tier_data = cost.for_tier(req.tier)
        results.append(
            {
                "name": req.name,
                "tier": req.tier,
                "free": cost.free,
                "monthly_usd": 0.0 if cost.free else (tier_data.monthly_usd if tier_data else None),
                "breakdown": [i.model_dump() for i in tier_data.breakdown] if tier_data else [],
                "notes": cost.notes or None,
                "cost_details": cost.raw_text or None,
            }
        )

    return json.dumps({"cloud": cloud, "modules": results}, indent=2)


@mcp.tool
def generate_module_code(
    cloud: str,
    module_name: str,
    name_prefix: str,
    config: dict[str, str] | None = None,
    include_scaffold: bool = True,
    output_dir: str | None = None,
) -> str:
    """Generate Terraform code for a single module.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        module_name: Name of the module (e.g., 'vpc', 'ecs-cluster').
        name_prefix: Prefix for resource names (e.g., 'myapp-prod').
        config: Optional variable overrides.
        include_scaffold: Include terraform/provider/variable blocks (default true).
        output_dir: If provided, write generated code to main.tf in this directory.
    """
    code = generate_single_module(
        registry=registry,
        cloud=cloud,
        module_name=module_name,
        name_prefix=name_prefix,
        config=config,
        include_scaffold=include_scaffold,
    )
    if output_dir:
        out = Path(output_dir)
        out.mkdir(parents=True, exist_ok=True)
        (out / "main.tf").write_text(code)
        return f"Written to {out / 'main.tf'}\n\n{code}"
    return code


@mcp.tool
def generate_stack_code(
    cloud: str,
    modules: list[dict],
    project_name: str,
    environment: str = "prod",
    region: str | None = None,
    backend: str | None = None,
    output_dir: str | None = None,
) -> str:
    """Generate a complete multi-module Terraform stack.

    Auto-resolves transitive dependencies, topologically orders modules,
    and generates wired module blocks.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        modules: List of {name, instance_name?, config?} for each module.
        project_name: Project name (used as prefix).
        environment: Environment name (default 'prod').
        region: Cloud region (defaults to cloud-specific default).
        backend: Optional backend configuration type.
        output_dir: If provided, write generated stack to main.tf in this directory.
    """
    requests = [StackModuleRequest(**m) for m in modules]
    code = generate_stack(
        registry=registry,
        cloud=cloud,
        modules=requests,
        project_name=project_name,
        environment=environment,
        region=region,
        backend=backend,
    )
    if output_dir:
        out = Path(output_dir)
        out.mkdir(parents=True, exist_ok=True)
        (out / "main.tf").write_text(code)
        return f"Stack written to {out / 'main.tf'}\n\n{code}"
    return code


# ============================================================
# Resource-mirror tools (for frameworks that support tools only)
# ============================================================


@mcp.tool
def get_module_readme(cloud: str, module_name: str) -> str:
    """Get the README.md content for a specific module.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        module_name: Name of the module.
    """
    module = registry.get(cloud, module_name)
    if not module:
        return f"Module '{module_name}' not found in {cloud}."
    return module.readme or "No README available."


@mcp.tool
def get_module_examples(cloud: str, module_name: str) -> str:
    """Get the examples/main.tf content for a specific module.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        module_name: Name of the module.
    """
    module = registry.get(cloud, module_name)
    if not module:
        return f"Module '{module_name}' not found in {cloud}."
    return module.examples or "No examples available."


@mcp.tool
def get_dependency_graph(cloud: str) -> str:
    """Get a text representation of the module dependency graph.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
    """
    return get_dependency_graph_text(cloud)


@mcp.tool
def get_conventions() -> str:
    """Get Terraform conventions used by this module catalog."""
    return conventions_resource()


# ============================================================
# Terraform executor tools
# ============================================================


def _run_terraform(args: list[str], working_dir: str, timeout: int = 300) -> str:
    result = subprocess.run(
        ["terraform", *args],
        cwd=working_dir,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    output = (result.stdout + result.stderr).strip()
    if result.returncode != 0:
        return f"terraform {args[0]} failed (exit {result.returncode}):\n{output}"
    return output


@mcp.tool
def terraform_init(working_dir: str) -> str:
    """Run terraform init in a directory.

    Args:
        working_dir: Path to the directory containing .tf files.
    """
    return _run_terraform(["init", "-input=false"], working_dir)


@mcp.tool
def terraform_plan(working_dir: str, var_file: str | None = None) -> str:
    """Run terraform plan and return the output.

    Args:
        working_dir: Path to the directory containing .tf files.
        var_file: Optional path to a .tfvars file.
    """
    args = ["plan", "-input=false"]
    if var_file:
        args += [f"-var-file={var_file}"]
    return _run_terraform(args, working_dir)


@mcp.tool
def terraform_apply(working_dir: str, auto_approve: bool = False) -> str:
    """Run terraform apply.

    Requires auto_approve=True to actually apply — this is a guard against
    accidental infrastructure changes.

    Args:
        working_dir: Path to the directory containing .tf files.
        auto_approve: Must be True to apply. If False, returns a dry-run reminder.
    """
    if not auto_approve:
        return "Set auto_approve=True to apply. Review the terraform_plan output first."
    return _run_terraform(["apply", "-input=false", "-auto-approve"], working_dir)


@mcp.tool
def terraform_output(working_dir: str) -> str:
    """Get terraform outputs as JSON.

    Args:
        working_dir: Path to the directory containing .tf files.
    """
    return _run_terraform(["output", "-json"], working_dir)


@mcp.tool
def estimate_stack_costs(cloud: str, modules: list[str], tier: str = "prod") -> str:
    """Estimate total monthly cost for a complete stack.

    Auto-resolves transitive dependencies (same as generate_stack_code) and
    returns a per-module breakdown with a grand total.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        modules: Module names to include (e.g. ['vpc', 'eks-cluster']).
        tier: Environment tier — dev, staging, or prod (default prod).
    """
    all_names = resolve_transitive_dependencies(cloud, modules)
    line_items = []
    total = 0.0
    has_unknown = False

    for name in all_names:
        module = registry.get(cloud, name)
        if not module:
            continue
        cost = module.cost_estimate
        if cost.free:
            line_items.append({"module": name, "monthly_usd": 0.0, "free": True})
            continue
        tier_data = cost.for_tier(tier)
        if tier_data:
            total += tier_data.monthly_usd
            line_items.append({
                "module": name,
                "monthly_usd": tier_data.monthly_usd,
                "breakdown": [i.model_dump() for i in tier_data.breakdown],
                "notes": cost.notes or None,
            })
        else:
            has_unknown = True
            line_items.append({
                "module": name,
                "monthly_usd": None,
                "note": "No structured cost data — check module cost_details",
            })

    return json.dumps(
        {
            "cloud": cloud,
            "tier": tier,
            "total_monthly_usd": round(total, 2),
            "has_unknown_costs": has_unknown,
            "modules": line_items,
        },
        indent=2,
    )


@mcp.tool
def compare_tier_costs(cloud: str, modules: list[str]) -> str:
    """Compare dev/staging/prod costs for a set of modules side-by-side.

    Useful for environment budgeting and understanding how costs scale
    between tiers before provisioning.

    Args:
        cloud: Cloud provider (aws, azure, gcp).
        modules: Module names to compare.
    """
    tiers = ["dev", "staging", "prod"]
    rows = []
    totals: dict[str, float] = {t: 0.0 for t in tiers}
    has_unknown = False

    for name in modules:
        module = registry.get(cloud, name)
        if not module:
            rows.append({"module": name, "error": "Module not found"})
            continue
        cost = module.cost_estimate
        row: dict = {"module": name, "free": cost.free}
        for t in tiers:
            if cost.free:
                row[f"{t}_monthly_usd"] = 0.0
            else:
                tier_data = cost.tiers.get(t)
                if tier_data:
                    row[f"{t}_monthly_usd"] = tier_data.monthly_usd
                    totals[t] += tier_data.monthly_usd
                else:
                    row[f"{t}_monthly_usd"] = None
                    has_unknown = True
        rows.append(row)

    return json.dumps(
        {
            "cloud": cloud,
            "modules": rows,
            "totals": {f"{t}_monthly_usd": round(v, 2) for t, v in totals.items()},
            "has_unknown_costs": has_unknown,
        },
        indent=2,
    )


# ============================================================
# Resources
# ============================================================


@mcp.resource("modules://catalog")
def catalog_resource() -> str:
    """Full module catalog listing across all clouds."""
    return list_modules()


@mcp.resource("modules://{cloud}/catalog")
def cloud_catalog_resource(cloud: str) -> str:
    """Module catalog listing for a specific cloud."""
    return list_modules(cloud=cloud)


@mcp.resource("modules://{cloud}/{module_name}/readme")
def module_readme(cloud: str, module_name: str) -> str:
    """Module README.md content."""
    module = registry.get(cloud, module_name)
    if not module:
        return f"Module '{module_name}' not found in {cloud}."
    return module.readme


@mcp.resource("modules://{cloud}/{module_name}/examples")
def module_examples(cloud: str, module_name: str) -> str:
    """Module examples/main.tf content."""
    module = registry.get(cloud, module_name)
    if not module:
        return f"Module '{module_name}' not found in {cloud}."
    return module.examples or "No examples available."


@mcp.resource("modules://{cloud}/dependency-graph")
def dependency_graph_resource(cloud: str) -> str:
    """Text representation of the module dependency graph for a cloud."""
    return get_dependency_graph_text(cloud)


@mcp.resource("modules://conventions")
def conventions_resource() -> str:
    """Terraform conventions used by this module catalog."""
    return """\
Terraform Conventions
=====================

Module Structure: modules/<name>/ with main.tf, variables.tf, outputs.tf, versions.tf, README.md, examples/
Terraform version: >= 1.5.0
Naming: name_prefix variable, snake_case variables/outputs, hyphen-separated module dirs
Argument order: meta -> identity -> core config -> feature toggles -> tags/labels
Security: encryption on, logging on, public access off by default (all overridable)
Cost comments: top of main.tf with per-resource breakdown

Cloud-specific:
  AWS:   provider hashicorp/aws ~> 5.0, var.tags (map(string)), var.region
  Azure: provider hashicorp/azurerm ~> 3.0, var.tags (map(string)), var.location
  GCP:   provider hashicorp/google ~> 5.0, var.labels (map(string)), var.region + var.project_id
"""


def main() -> None:
    """Entry point for the tf-mcp CLI."""
    import argparse

    parser = argparse.ArgumentParser(description="Terraform Modules MCP Server")
    parser.add_argument(
        "--transport",
        choices=["stdio", "sse", "streamable-http"],
        default="stdio",
        help="Transport protocol (default: stdio for Claude Code, sse/streamable-http for multi-agent)",
    )
    parser.add_argument("--host", default="127.0.0.1", help="Host for HTTP transport")
    parser.add_argument("--port", type=int, default=8000, help="Port for HTTP transport")
    args = parser.parse_args()
    mcp.run(transport=args.transport, host=args.host, port=args.port)


if __name__ == "__main__":
    main()
