########################################
# Storage Account Module -- Example Configurations
########################################
#
# | Configuration                         | Cost/mo    | Use case                              |
# |---------------------------------------|------------|---------------------------------------|
# | Standard LRS, Hot, 10 GB             | ~$0.18     | Dev, function app staging             |
# | Standard ZRS, Hot, 100 GB + endpoint | ~$9/mo     | Production app data                   |
# | GRS, Cool, 1 TB (archival)           | ~$10-12    | Backup, compliance retention          |
#

########################################
# Dev -- minimal, public access with key auth
########################################

module "storage_dev" {
  source = "../"

  name_prefix         = "myappdev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  account_tier             = "Standard"
  replication_type         = "LRS"
  access_tier              = "Hot"
  enable_public_network_access = true
  enable_shared_access_key     = true  # Dev convenience

  network_default_action = "Allow" # Open for dev

  blob_soft_delete_days      = 7
  container_soft_delete_days = 7

  containers = [
    { name = "uploads" },
    { name = "exports" }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production app storage -- private endpoint, no keys
########################################

module "storage_prod" {
  source = "../"

  name_prefix         = "myappprod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  account_tier             = "Standard"
  replication_type         = "ZRS"       # Zone-redundant
  access_tier              = "Hot"
  enable_public_network_access = false   # Private endpoint only
  enable_shared_access_key     = false   # RBAC / managed identity only

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_blob.zone_id

  blob_soft_delete_days      = 30
  container_soft_delete_days = 30
  enable_blob_versioning     = true

  containers = [
    { name = "uploads" },
    { name = "exports" },
    { name = "backups" }
  ]

  # Move to Cool after 30 days, delete after 365 days
  lifecycle_rules = [
    {
      name                    = "archive-old-uploads"
      prefix_match            = ["uploads/"]
      tier_to_cool_after_days = 30
      delete_after_days       = 365
    }
  ]

  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  tags = {
    Environment = "production"
    CostCenter  = "eng-123"
  }
}

########################################
# Long-term archival / compliance
########################################

module "storage_archive" {
  source = "../"

  name_prefix         = "myapparchive"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  account_tier             = "Standard"
  replication_type         = "GRS"      # Geo-redundant for DR
  access_tier              = "Cool"
  enable_public_network_access = false
  enable_shared_access_key     = false
  enable_blob_versioning       = true

  private_endpoint_subnet_id = module.vnet.database_subnet_ids[0]
  private_dns_zone_id        = module.dns_blob.zone_id

  blob_soft_delete_days = 90

  lifecycle_rules = [
    {
      name                       = "tier-to-archive"
      tier_to_archive_after_days = 90
      delete_after_days          = 2555 # 7 years
    }
  ]

  tags = {
    Environment = "production"
    Compliance  = "sox"
  }
}
