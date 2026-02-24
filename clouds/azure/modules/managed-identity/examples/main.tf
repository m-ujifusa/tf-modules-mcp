########################################
# Managed Identity Module -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo | Use case                              |
# |----------------------------------------|---------|---------------------------------------|
# | Identity only (no role assignments)    | $0      | Base identity, roles assigned later   |
# | Identity with Storage Blob Reader      | $0      | App reads from a storage account      |
# | Identity with multiple role scopes     | $0      | Cross-resource access (prod pattern)  |
#

########################################
# Minimal -- identity only, no role assignments
########################################

module "identity_minimal" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  tags = {
    Environment = "dev"
  }
}

########################################
# App identity -- Storage Blob Data Reader
########################################

module "identity_app" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  role_assignments = [
    {
      scope                = azurerm_storage_account.example.id
      role_definition_name = "Storage Blob Data Reader"
    }
  ]

  tags = {
    Environment = "production"
    Component   = "app"
  }
}

########################################
# Ops identity -- multiple scopes (Key Vault + ACR pull)
########################################

module "identity_ops" {
  source = "../"

  name_prefix         = "myapp-ops"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  role_assignments = [
    {
      scope                = azurerm_key_vault.example.id
      role_definition_name = "Key Vault Secrets User"
    },
    {
      scope                = azurerm_container_registry.example.id
      role_definition_name = "AcrPull"
    },
    {
      scope                = "/subscriptions/${var.subscription_id}/resourceGroups/${azurerm_resource_group.example.name}"
      role_definition_name = "Reader"
    }
  ]

  tags = {
    Environment = "production"
    Component   = "ops"
  }
}
