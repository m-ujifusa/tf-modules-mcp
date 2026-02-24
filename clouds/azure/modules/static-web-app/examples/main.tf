########################################
# Static Web App Module -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo | Use case                                    |
# |----------------------------------------|---------|---------------------------------------------|
# | Free tier, no custom domain (dev)      | $0      | Dev/test, preview deployments               |
# | Standard tier, custom domain (prod)    | ~$9     | Production SPA/JAMstack site                |
# | Standard tier, multiple custom domains | ~$9     | Prod site with www + apex domain            |
#

########################################
# Dev -- Free tier, default hostname only
########################################

module "swa_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_tier = "Free"

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- Standard, single custom domain
########################################

module "swa_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_tier = "Standard"

  custom_domains = [
    {
      domain_name     = "app.example.com"
      validation_type = "cname-delegation"
    }
  ]

  tags = {
    Environment = "production"
    CostCenter  = "frontend-404"
  }
}

########################################
# Production -- Standard, www + apex domain
########################################

module "swa_apex" {
  source = "../"

  name_prefix         = "myapp-apex"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_tier = "Standard"

  custom_domains = [
    {
      domain_name     = "www.example.com"
      validation_type = "cname-delegation"
    },
    {
      # Apex domain requires TXT token validation (no CNAME at root)
      domain_name     = "example.com"
      validation_type = "dns-txt-token"
    }
  ]

  tags = {
    Environment = "production"
    Purpose     = "marketing-site"
  }
}
