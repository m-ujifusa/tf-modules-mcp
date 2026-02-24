########################################
# Key Vault Module -- Example Configurations
########################################
#
# | Configuration                         | Cost/mo    | Use case                              |
# |---------------------------------------|------------|---------------------------------------|
# | Standard, public (dev)                | < $1       | Dev/test secrets                      |
# | Standard, private endpoint (prod)     | ~$8-10     | Production secrets, no public access  |
# | Premium, private endpoint (compliance)| ~$10+/key  | HSM-backed keys, compliance           |
#

########################################
# Dev -- Standard, public access with IP restriction
########################################

module "kv_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name                     = "standard"
  enable_purge_protection      = false # Allow destroy in dev
  soft_delete_retention_days   = 7
  enable_rbac_authorization    = true
  enable_public_network_access = true

  network_acls_default_action = "Deny"
  network_acls_bypass         = ["AzureServices"]
  network_acls_ip_rules       = ["203.0.113.0/24"] # Office IP range

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- private endpoint, RBAC, audit logs
########################################

module "kv_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name                     = "standard"
  enable_purge_protection      = true
  soft_delete_retention_days   = 90
  enable_rbac_authorization    = true
  enable_public_network_access = false

  # Private endpoint in the database subnet
  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]

  # Register in the private DNS zone
  private_dns_zone_id = module.dns_kv.zone_id

  # Audit logging
  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "security-456"
  }
}

########################################
# Compliance -- Premium SKU, HSM-backed keys
########################################

module "kv_hsm" {
  source = "../"

  name_prefix         = "myapp-compliance"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name                     = "premium" # HSM-backed keys
  enable_purge_protection      = true
  soft_delete_retention_days   = 90
  enable_rbac_authorization    = true
  enable_public_network_access = false

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_kv.zone_id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    Compliance  = "pci-dss"
  }
}

########################################
# DNS zone for Key Vault private endpoint
########################################
# Must be created before the Key Vault private endpoint.

module "dns_kv" {
  source = "../private-dns-zone"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  zone_name           = "privatelink.vaultcore.azure.net"

  vnet_links = [
    {
      name    = "myapp-prod-vnet-link"
      vnet_id = module.vnet.vnet_id
    }
  ]

  tags = {
    Environment = "production"
  }
}
