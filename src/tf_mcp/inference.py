"""Wiring and dependency inference from HCL module interfaces.

Analyzes source module outputs and target module variables to automatically
derive dependency relationships and output-to-input wiring maps.
"""

from __future__ import annotations

from dataclasses import dataclass, field

from tf_mcp.models import ModuleInfo

# Variables that are stack-level (passed at the root, not wired between modules)
STACK_LEVEL_VARS = frozenset({
    "name_prefix",
    "tags",
    "labels",
    "environment",
    "resource_group_name",
    "location",
    "region",
    "project_id",
})


@dataclass
class InferenceResult:
    """Result of running wiring inference across a set of modules."""

    # {(source, target): {source_output: target_input}}
    wiring: dict[tuple[str, str], dict[str, str]] = field(default_factory=dict)

    # {module_name: [dependency_name, ...]}
    dependencies: dict[str, list[str]] = field(default_factory=dict)

    # {module_name: layer_number}
    layers: dict[str, int] = field(default_factory=dict)

    # {(source, target): [(target_var, [candidate_outputs...])]}
    ambiguous: dict[tuple[str, str], list[tuple[str, list[str]]]] = field(
        default_factory=dict
    )


def _is_plural_mismatch(output_name: str, var_name: str) -> bool:
    """Check if output is a list (_ids) but variable expects a scalar (_id)."""
    if output_name.endswith("_ids") and var_name.endswith("_id"):
        return True
    if output_name.endswith("_arns") and var_name.endswith("_arn"):
        return True
    if output_name.endswith("_names") and var_name.endswith("_name"):
        return True
    return False


def _suffix_match(output_name: str, var_name: str) -> bool:
    """Check if output_name ends with _<var_name> (prefix-qualified match)."""
    return output_name.endswith(f"_{var_name}") and output_name != var_name


def infer_wiring(modules: dict[str, ModuleInfo]) -> InferenceResult:
    """Infer wiring, dependencies, and layers from module interfaces.

    For each (source, target) module pair, matches source outputs against
    target variables using:
    1. Exact match: output name == variable name
    2. Suffix match: output name ends with _<variable_name> (unambiguous only)

    Skips stack-level variables and plural mismatches.
    """
    result = InferenceResult()

    # Build output and variable indexes
    module_outputs: dict[str, set[str]] = {}
    module_vars: dict[str, set[str]] = {}

    for name, mod in modules.items():
        module_outputs[name] = {o.name for o in mod.outputs}
        module_vars[name] = {v.name for v in mod.variables} - STACK_LEVEL_VARS

    # For each (source, target) pair, find wirings
    module_names = sorted(modules.keys())
    for source in module_names:
        src_outputs = module_outputs[source]
        if not src_outputs:
            continue

        for target in module_names:
            if source == target:
                continue

            tgt_vars = module_vars[target]
            if not tgt_vars:
                continue

            pair_wiring: dict[str, str] = {}
            pair_ambiguous: list[tuple[str, list[str]]] = []

            for var_name in sorted(tgt_vars):
                candidates: list[str] = []

                for out_name in src_outputs:
                    # Skip plural mismatches
                    if _is_plural_mismatch(out_name, var_name):
                        continue

                    # Exact match
                    if out_name == var_name:
                        candidates.append(out_name)
                        continue

                    # Suffix match
                    if _suffix_match(out_name, var_name):
                        candidates.append(out_name)

                if len(candidates) == 1:
                    pair_wiring[candidates[0]] = var_name
                elif len(candidates) > 1:
                    pair_ambiguous.append((var_name, sorted(candidates)))

            if pair_wiring:
                result.wiring[(source, target)] = pair_wiring

            if pair_ambiguous:
                result.ambiguous[(source, target)] = pair_ambiguous

    # Derive dependencies from wiring
    for source, target in result.wiring:
        result.dependencies.setdefault(target, [])
        if source not in result.dependencies[target]:
            result.dependencies[target].append(source)

    # Ensure all modules have a dependencies entry
    for name in module_names:
        result.dependencies.setdefault(name, [])

    # Sort dependencies for determinism
    for name in result.dependencies:
        result.dependencies[name].sort()

    # Compute layers: no deps = layer 1, otherwise max(dep layers) + 1
    result.layers = _compute_layers(result.dependencies)

    return result


def _compute_layers(dependencies: dict[str, list[str]]) -> dict[str, int]:
    """Compute layer numbers from dependency graph."""
    layers: dict[str, int] = {}

    def _layer(name: str, visited: set[str] | None = None) -> int:
        if name in layers:
            return layers[name]

        if visited is None:
            visited = set()
        if name in visited:
            # Circular dependency — assign layer 99
            return 99
        visited.add(name)

        deps = dependencies.get(name, [])
        if not deps:
            layers[name] = 1
        else:
            max_dep_layer = max(_layer(d, visited) for d in deps)
            layers[name] = max_dep_layer + 1

        return layers[name]

    for name in dependencies:
        _layer(name)

    return layers
