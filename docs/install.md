# Install

## Claude Code
Add to `~/.mcp.json` (global) or `.claude/mcp.json` (per project):

```json
{
  "mcpServers": {
    "tf-modules": {
      "command": "uvx",
      "args": ["tf-mcp"],
      "env": {
        "TF_MODULES_AWS_DIR": "/path/to/aws-tf/modules",
        "TF_MODULES_AZURE_DIR": "/path/to/azure-tf/modules",
        "TF_MODULES_GCP_DIR": "/path/to/gcp-tf/modules"
      }
    }
  }
}
```

Only include the `env` entries for clouds you have modules for.

## pip

```bash
pip install tf-mcp
```
