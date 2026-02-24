"""YAML metadata loading and 3-tier resolution (YAML > inference > legacy).

MetadataStore eagerly resolves all module metadata at startup:
1. Load module.yaml from each module's source_path (if exists)
2. Run HCL inference across all modules per cloud
3. For each field: YAML value (if set) > inferred value > legacy Python dict

module.yaml format (all fields optional):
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
"""

from __future__ import annotations

import importlib
from pathlib import Path
from types import ModuleType

import yaml

from tf_mcp.inference import infer_wiring
from tf_mcp.models import ModuleInfo


def _load_yaml(module_info: ModuleInfo) -> dict | None:
    """Load module.yaml from a module's source directory."""
    if not module_info.source_path:
        return None
    yaml_path = Path(module_info.source_path) / "module.yaml"
    if not yaml_path.exists():
        return None
    with open(yaml_path) as f:
        data = yaml.safe_load(f)
    return data if isinstance(data, dict) else None


def _get_legacy_module(cloud: str) -> ModuleType | None:
    """Import the legacy clouds/<cloud>.py module."""
    try:
        return importlib.import_module(f"tf_mcp.clouds.{cloud}")
    except ImportError:
        return None


class MetadataStore:
    """Resolved metadata for all modules across all clouds.

    Resolution order per field: YAML > HCL inference > legacy Python dict.
    """

    def __init__(self, registry: object) -> None:
        # Per-cloud resolved data
        self._layers: dict[str, dict[str, int]] = {}
        self._dependencies: dict[str, dict[str, list[str]]] = {}
        self._wiring: dict[str, dict[tuple[str, str], dict[str, str]]] = {}
        self._identity_defaults: dict[str, dict[str, dict[str, str]]] = {}
        self._key_outputs: dict[str, dict[str, list[str]]] = {}
        self._short_names: dict[str, dict[str, str]] = {}
        self._descriptions: dict[str, dict[str, str]] = {}

        self._resolve(registry)

    def _resolve(self, registry: object) -> None:
        """Resolve all metadata for all clouds."""
        for cloud in registry.clouds:  # type: ignore[attr-defined]
            modules: dict[str, ModuleInfo] = {}
            for name in registry.list_names(cloud):  # type: ignore[attr-defined]
                mod = registry.get(cloud, name)  # type: ignore[attr-defined]
                if mod:
                    modules[name] = mod

            if not modules:
                continue

            # Load YAML metadata per module
            yaml_data: dict[str, dict] = {}
            for name, mod in modules.items():
                data = _load_yaml(mod)
                if data:
                    yaml_data[name] = data

            # Run HCL inference
            inference = infer_wiring(modules)

            # Load legacy Python dicts
            legacy = _get_legacy_module(cloud)

            # Resolve each field with YAML > inference > legacy priority
            self._resolve_cloud(cloud, modules, yaml_data, inference, legacy)

    def _resolve_cloud(
        self,
        cloud: str,
        modules: dict[str, ModuleInfo],
        yaml_data: dict[str, dict],
        inference: object,
        legacy: ModuleType | None,
    ) -> None:
        """Resolve metadata for one cloud."""
        from tf_mcp.inference import InferenceResult

        inf: InferenceResult = inference  # type: ignore[assignment]

        legacy_layers = getattr(legacy, "MODULE_LAYERS", {}) if legacy else {}
        legacy_deps = getattr(legacy, "DIRECT_DEPENDENCIES", {}) if legacy else {}
        legacy_wiring = getattr(legacy, "WIRING_MAP", {}) if legacy else {}
        legacy_id_defaults = getattr(legacy, "IDENTITY_DEFAULTS", {}) if legacy else {}
        legacy_key_outputs = getattr(legacy, "KEY_OUTPUTS", {}) if legacy else {}
        legacy_short_names = getattr(legacy, "SHORT_NAMES", {}) if legacy else {}
        legacy_descriptions = (
            getattr(legacy, "MODULE_DESCRIPTIONS", {}) if legacy else {}
        )

        cloud_layers: dict[str, int] = {}
        cloud_deps: dict[str, list[str]] = {}
        cloud_wiring: dict[tuple[str, str], dict[str, str]] = {}
        cloud_id_defaults: dict[str, dict[str, str]] = {}
        cloud_key_outputs: dict[str, list[str]] = {}
        cloud_short_names: dict[str, str] = {}
        cloud_descriptions: dict[str, str] = {}

        for name in sorted(modules):
            yd = yaml_data.get(name, {})

            # Layer
            if "layer" in yd:
                cloud_layers[name] = yd["layer"]
            elif name in inf.layers:
                cloud_layers[name] = inf.layers[name]
            elif name in legacy_layers:
                cloud_layers[name] = legacy_layers[name]
            else:
                cloud_layers[name] = 1

            # Dependencies
            if "dependencies" in yd:
                cloud_deps[name] = list(yd["dependencies"])
            elif name in inf.dependencies:
                cloud_deps[name] = list(inf.dependencies[name])
            elif name in legacy_deps:
                cloud_deps[name] = list(legacy_deps[name])
            else:
                cloud_deps[name] = []

            # Wiring (per source->target pair where target == name)
            yaml_wiring = yd.get("wiring", {})
            for source_name in yaml_wiring:
                pair = (source_name, name)
                cloud_wiring[pair] = dict(yaml_wiring[source_name])

            # Identity defaults
            if "identity_defaults" in yd:
                cloud_id_defaults[name] = dict(yd["identity_defaults"])
            elif name in legacy_id_defaults:
                cloud_id_defaults[name] = dict(legacy_id_defaults[name])

            # Key outputs
            if "key_outputs" in yd:
                cloud_key_outputs[name] = list(yd["key_outputs"])
            elif name in legacy_key_outputs:
                cloud_key_outputs[name] = list(legacy_key_outputs[name])

            # Short name
            if "short_name" in yd:
                cloud_short_names[name] = yd["short_name"]
            elif name in legacy_short_names:
                cloud_short_names[name] = legacy_short_names[name]

            # Description
            if "description" in yd:
                cloud_descriptions[name] = yd["description"]
            elif name in legacy_descriptions:
                cloud_descriptions[name] = legacy_descriptions[name]

        # Fill in inferred/legacy wiring for pairs not already covered by YAML
        all_wiring_pairs: set[tuple[str, str]] = set()
        all_wiring_pairs.update(inf.wiring.keys())
        all_wiring_pairs.update(legacy_wiring.keys())

        for pair in all_wiring_pairs:
            if pair in cloud_wiring:
                continue  # YAML already set this pair
            source, target = pair
            if source not in modules or target not in modules:
                continue
            # Check if target's dependencies (resolved above) include source
            if source not in cloud_deps.get(target, []):
                continue
            # Prefer legacy (more curated) over inference for wiring
            if pair in legacy_wiring:
                cloud_wiring[pair] = dict(legacy_wiring[pair])
            elif pair in inf.wiring:
                cloud_wiring[pair] = dict(inf.wiring[pair])

        self._layers[cloud] = cloud_layers
        self._dependencies[cloud] = cloud_deps
        self._wiring[cloud] = cloud_wiring
        self._identity_defaults[cloud] = cloud_id_defaults
        self._key_outputs[cloud] = cloud_key_outputs
        self._short_names[cloud] = cloud_short_names
        self._descriptions[cloud] = cloud_descriptions

    # -- Public API (mirrors dependencies.py function signatures) --

    def get_module_layers(self, cloud: str) -> dict[str, int]:
        return self._layers.get(cloud, {})

    def get_module_descriptions(self, cloud: str) -> dict[str, str]:
        return self._descriptions.get(cloud, {})

    def get_direct_dependencies(self, cloud: str, module_name: str) -> list[str]:
        return self._dependencies.get(cloud, {}).get(module_name, [])

    def get_wiring_map(self, cloud: str) -> dict[tuple[str, str], dict[str, str]]:
        return self._wiring.get(cloud, {})

    def get_identity_defaults(self, cloud: str, module_name: str) -> dict[str, str]:
        return self._identity_defaults.get(cloud, {}).get(module_name, {})

    def get_key_outputs(self, cloud: str) -> dict[str, list[str]]:
        return self._key_outputs.get(cloud, {})

    def get_short_name(self, cloud: str, module_name: str) -> str:
        short = self._short_names.get(cloud, {})
        return short.get(module_name, module_name.replace("-", "_"))

    def get_dependents(self, cloud: str, module_name: str) -> list[str]:
        deps = self._dependencies.get(cloud, {})
        result: list[str] = []
        for target, sources in deps.items():
            if module_name in sources:
                result.append(target)
        return result
