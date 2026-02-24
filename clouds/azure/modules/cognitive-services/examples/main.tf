########################################
# Cognitive Services Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo      | Use case                                       |
# |--------------------------------------------|--------------|------------------------------------------------|
# | OpenAI S0, private endpoint (prod)         | Usage-based  | GPT-4o/embeddings, private network access      |
# | TextAnalytics F0 (dev)                     | $0           | Dev/test NLP (sentiment, entities, key phrases)|
# | ComputerVision S1, public + IP ACL (prod)  | Usage-based  | Image analysis with IP allowlist               |
#

########################################
# Dev -- Text Analytics, free tier, public access
########################################

module "text_analytics_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  kind     = "TextAnalytics"
  sku_name = "F0" # Free tier: 5,000 transactions/mo

  # Dev: allow public access, enable local key auth for quick iteration
  public_network_access_enabled = true
  local_auth_enabled            = true

  custom_subdomain_name = "myapp-dev-text"

  tags = {
    Environment = "dev"
  }
}

########################################
# Production OpenAI -- private endpoint, Entra-only auth
########################################

module "openai_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  kind     = "OpenAI"
  sku_name = "S0" # Required for OpenAI

  # Required for OpenAI and private endpoints — must be globally unique
  custom_subdomain_name = "myapp-prod-openai"

  # Zero-trust: no public access, Entra ID auth only
  public_network_access_enabled = false
  local_auth_enabled            = false

  # Private endpoint for network-isolated access
  private_endpoint_subnet_id = module.vnet.private_subnet_ids[0]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "ai-505"
  }
}

########################################
# Computer Vision -- IP ACL, CMK encryption
########################################

module "computer_vision_prod" {
  source = "../"

  name_prefix         = "myapp-cv"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  kind     = "ComputerVision"
  sku_name = "S1"

  custom_subdomain_name = "myapp-cv-prod"

  # Public access restricted to known CIDRs
  public_network_access_enabled = true
  local_auth_enabled            = false

  allowed_ip_ranges = [
    "203.0.113.0/24", # Office network
    "198.51.100.0/24" # VPN exit
  ]

  # Customer-managed key encryption for compliance
  cmk_key_vault_key_id = azurerm_key_vault_key.cmk.id

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    Compliance  = "gdpr"
  }
}
