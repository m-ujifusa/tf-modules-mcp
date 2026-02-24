"""Pydantic data models for the Terraform MCP server."""

from __future__ import annotations

from pydantic import BaseModel, Field


class VariableInfo(BaseModel):
    """A Terraform variable parsed from variables.tf."""

    name: str
    type: str
    description: str = ""
    default: str | None = None
    required: bool = True
    validation: str | None = None


class OutputInfo(BaseModel):
    """A Terraform output parsed from outputs.tf."""

    name: str
    description: str = ""


class CostLineItem(BaseModel):
    """A single line item in a cost breakdown."""

    label: str
    monthly_usd: float
    notes: str = ""


class TierCost(BaseModel):
    """Cost estimate for a specific environment tier."""

    monthly_usd: float
    breakdown: list[CostLineItem] = Field(default_factory=list)


class CostEstimate(BaseModel):
    """Cost information for a Terraform module.

    Structured data (tiers) is populated from module.yaml and takes
    precedence. Raw text is the legacy fallback from main.tf comments.
    """

    # Legacy: raw text from main.tf comment block
    raw_text: str = ""
    line_items: list[str] = Field(default_factory=list)
    # Structured: from module.yaml cost block
    tiers: dict[str, TierCost] = Field(default_factory=dict)
    notes: str = ""
    free: bool = False

    def for_tier(self, tier: str) -> TierCost | None:
        """Return cost data for a tier, falling back to prod then any available."""
        return (
            self.tiers.get(tier)
            or self.tiers.get("prod")
            or (next(iter(self.tiers.values())) if self.tiers else None)
        )


class ModuleInfo(BaseModel):
    """Complete parsed information for one Terraform module."""

    name: str
    cloud: str = ""
    description: str = ""
    variables: list[VariableInfo] = Field(default_factory=list)
    outputs: list[OutputInfo] = Field(default_factory=list)
    cost_estimate: CostEstimate = Field(default_factory=CostEstimate)
    readme: str = ""
    examples: str = ""
    source_path: str = ""


class WiringEntry(BaseModel):
    """Maps a source module output to a target module input."""

    source_output: str
    target_input: str


class ModuleDependency(BaseModel):
    """Dependency relationship between two modules."""

    source: str
    target: str
    wiring: list[WiringEntry] = Field(default_factory=list)


class StackModuleRequest(BaseModel):
    """A module requested for stack generation."""

    name: str
    instance_name: str | None = None
    config: dict[str, str] = Field(default_factory=dict)


class CostRequest(BaseModel):
    """A module + tier pair for cost estimation."""

    name: str
    tier: str = "dev"
