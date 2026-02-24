########################################
# Container Registry Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US):
#
# | Configuration                        | Registry | Geo-Replicas | Total      |
# |--------------------------------------|----------|--------------|------------|
# | Dev (Basic)                          | $5       | $0           | ~$5/mo     |
# | Staging (Standard)                   | $20      | $0           | ~$20/mo    |
# | Prod (Premium, no geo-replication)   | $50      | $0           | ~$50/mo    |
# | Prod (Premium, 1 geo-replica)        | $50      | $50          | ~$100/mo   |
# | Prod (Premium, 2 geo-replicas)       | $50      | $100         | ~$150/mo   |
#
# Additional variable costs:
#   Storage overage: ~$0.003/GB/day beyond included storage
#   Private endpoints: ~$7.30/mo per endpoint + $0.01/GB processed
#   ACR Tasks (builds): $0.0001/vCPU-second
#

########################################
# Dev -- ~$5/mo
########################################
# Basic SKU, minimal config. Good for personal projects,
# development, and CI/CD pipelines with low image volume.

module "acr_dev" {
  source = "../"

  name_prefix         = "myappdev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku           = "Basic"
  admin_enabled = false

  tags = {
    Environment = "dev"
  }
}

########################################
# Staging -- ~$20/mo
########################################
# Standard SKU, more storage and webhooks. Mirrors prod
# configuration without Premium features.

module "acr_staging" {
  source = "../"

  name_prefix         = "myappstaging"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku           = "Standard"
  admin_enabled = false

  public_network_access_enabled = true

  tags = {
    Environment = "staging"
  }
}

########################################
# Production -- ~$50/mo (single region)
########################################
# Premium SKU with retention policy, network rules, and
# zone redundancy. No geo-replication (single region).

module "acr_prod" {
  source = "../"

  name_prefix         = "myappprod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku                     = "Premium"
  admin_enabled           = false
  zone_redundancy_enabled = true

  public_network_access_enabled = true
  retention_policy_days         = 30

  network_rule_set = {
    default_action             = "Deny"
    ip_rules                   = ["203.0.113.0/24"] # Replace with your office/VPN CIDR
    virtual_network_subnet_ids = []                 # Add subnet IDs for VNet access
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Production Multi-Region -- ~$100/mo
########################################
# Premium SKU with geo-replication for multi-region AKS
# deployments. Images are replicated to secondary regions
# for fast local pulls and disaster recovery.

module "acr_prod_multi_region" {
  source = "../"

  name_prefix         = "myappprodgeo"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku                     = "Premium"
  admin_enabled           = false
  zone_redundancy_enabled = true

  public_network_access_enabled = false
  retention_policy_days         = 30

  georeplications = [
    {
      location                = "westus2"
      zone_redundancy_enabled = true
      tags                    = { Region = "secondary" }
    },
  ]

  network_rule_set = {
    default_action             = "Deny"
    ip_rules                   = ["203.0.113.0/24"]
    virtual_network_subnet_ids = []
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Production with CMK Encryption -- ~$50/mo + Key Vault
########################################
# Premium SKU with customer-managed key encryption.
# Requires a Key Vault key and a user-assigned managed identity.

module "acr_prod_encrypted" {
  source = "../"

  name_prefix         = "myappprodenc"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku                     = "Premium"
  admin_enabled           = false
  zone_redundancy_enabled = true

  public_network_access_enabled = false
  retention_policy_days         = 30

  encryption = {
    key_vault_key_id   = azurerm_key_vault_key.example.id                 # Replace with your Key Vault key ID
    identity_client_id = azurerm_user_assigned_identity.example.client_id # Replace with your managed identity client ID
  }

  tags = {
    Environment = "production"
  }
}
