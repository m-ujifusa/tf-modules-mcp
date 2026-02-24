########################################
# API Management Module -- Example Configurations
########################################
#
# | Configuration                               | Cost/mo     | Use case                               |
# |---------------------------------------------|-------------|----------------------------------------|
# | Consumption (< 1M calls/mo)                | ~$0         | Low-traffic or event-driven APIs       |
# | Developer (1 unit, no SLA)                 | ~$50        | Dev/test environments                  |
# | Basic (1 unit, 99.9% SLA)                  | ~$147       | Internal APIs, low traffic             |
# | Standard (1 unit, 99.9% SLA)               | ~$735       | External-facing APIs                   |
# | Premium (1 unit, VNet, 99.99% SLA)         | ~$2,800     | Enterprise, VNet-injected              |
#

########################################
# Dev -- Developer tier with a simple REST API
########################################

module "apim_dev" {
  source = "../"

  name_prefix     = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location        = azurerm_resource_group.example.location

  publisher_name  = "My Company"
  publisher_email = "platform@example.com"

  sku_name     = "Developer"
  sku_capacity = 1

  apis = [
    {
      name         = "products-api"
      display_name = "Products API"
      path         = "products"
      service_url  = "https://myapp-dev.azurewebsites.net/api"
      protocols    = ["https"]
    }
  ]

  products = [
    {
      product_id   = "starter"
      display_name = "Starter"
      description  = "Free tier with rate limits"
      published    = true
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- Standard tier, imported OpenAPI spec, named values
########################################

module "apim_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  publisher_name  = "My Company"
  publisher_email = "platform@example.com"

  sku_name     = "Standard"
  sku_capacity = 1

  apis = [
    {
      name             = "products-v1"
      display_name     = "Products API v1"
      path             = "products/v1"
      service_url      = "https://myapp-prod.azurewebsites.net/api"
      openapi_spec_url = "https://myapp-prod.azurewebsites.net/swagger/v1/swagger.json"
    },
    {
      name         = "orders-v1"
      display_name = "Orders API v1"
      path         = "orders/v1"
      service_url  = "https://myapp-orders.azurewebsites.net/api"
    }
  ]

  products = [
    {
      product_id            = "external"
      display_name          = "External Partners"
      description           = "APIs for external partner integrations"
      subscription_required = true
      approval_required     = true
      published             = true
      subscriptions_limit   = 5
    },
    {
      product_id            = "internal"
      display_name          = "Internal"
      description           = "Internal microservices"
      subscription_required = false
      published             = true
    }
  ]

  # Named value referencing a Key Vault secret
  named_values = [
    {
      name                = "backend-api-key"
      display_name        = "Backend API Key"
      secret              = true
      key_vault_secret_id = azurerm_key_vault_secret.api_key.id
    },
    {
      name         = "backend-base-url"
      display_name = "Backend Base URL"
      value        = "https://myapp-prod.azurewebsites.net"
    }
  ]

  log_analytics_workspace_id = module.law.workspace_id

  tags = {
    Environment = "production"
    CostCenter  = "platform-101"
  }
}

########################################
# Enterprise -- Premium, VNet-injected
########################################

module "apim_enterprise" {
  source = "../"

  name_prefix         = "myapp-enterprise"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  publisher_name  = "My Company"
  publisher_email = "platform@example.com"

  sku_name     = "Premium"
  sku_capacity = 1

  zones = ["1", "2", "3"]  # Zone-redundant

  # Internal VNet injection -- APIM only reachable from within VNet
  virtual_network_type         = "Internal"
  subnet_id                    = azurerm_subnet.apim.id
  enable_public_network_access = false

  log_analytics_workspace_id = module.law.workspace_id

  tags = {
    Environment = "production"
    Tier        = "enterprise"
  }
}

########################################
# Dedicated APIM subnet (requires /29 minimum, /27 recommended)
########################################

resource "azurerm_subnet" "apim" {
  name                 = "myapp-apim-subnet"
  resource_group_name  = azurerm_resource_group.example.name
  virtual_network_name = module.vnet.vnet_name
  address_prefixes     = ["10.0.4.0/27"]
}
