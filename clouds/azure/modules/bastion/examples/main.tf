########################################
# Bastion Module -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo  | Use case                                 |
# |----------------------------------------|----------|------------------------------------------|
# | Developer SKU (dev/test)               | ~$3      | Dev access, no SLA, limited features     |
# | Basic SKU (prod, minimal)              | ~$140    | Production SSH/RDP, no tunneling needed  |
# | Standard SKU (prod, full features)     | ~$212    | Production with tunneling and file copy  |
#

########################################
# Dev -- Developer SKU (free tier)
########################################

module "bastion_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  # AzureBastionSubnet must be /26 minimum and named exactly "AzureBastionSubnet"
  subnet_id = module.vnet.bastion_subnet_id

  sku                = "Developer"
  copy_paste_enabled = true

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- Standard SKU with tunneling
########################################

module "bastion_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  subnet_id = module.vnet.bastion_subnet_id

  sku                    = "Standard"
  tunneling_enabled      = true  # Enables 'az network bastion ssh/rdp'
  file_copy_enabled      = true
  copy_paste_enabled     = true
  shareable_link_enabled = false # Disable for security

  tags = {
    Environment = "production"
    CostCenter  = "security-456"
  }
}

########################################
# Shared services -- Basic SKU for cost savings
########################################

module "bastion_shared" {
  source = "../"

  name_prefix         = "shared-prod"
  resource_group_name = azurerm_resource_group.shared.name
  location            = azurerm_resource_group.shared.location

  subnet_id = module.vnet_shared.bastion_subnet_id

  sku                = "Basic"
  copy_paste_enabled = true

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
