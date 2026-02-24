########################################
# Application Gateway Module -- Example Configurations
########################################
#
# | Configuration                              | Cost/mo    | Use case                              |
# |--------------------------------------------|------------|---------------------------------------|
# | Standard_v2 autoscale (0 min)             | ~$22+      | Dev, internal apps                    |
# | WAF_v2 autoscale (1 min CU)               | ~$50+      | Production, public-facing apps        |
# | WAF_v2 + zone-redundant + Key Vault certs | ~$55+      | High-availability production          |
#
# Prerequisites:
# - A dedicated /24 subnet in the VNet (cannot share with other resources)
# - User-assigned managed identity with Key Vault secret Get permission (for TLS certs)
#

########################################
# Simple HTTP gateway -- dev/internal
########################################

module "agw_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name = "Standard_v2"
  sku_tier = "Standard_v2"
  zones    = []  # No zone pinning for dev

  autoscale_min_capacity = 0
  autoscale_max_capacity = 2

  subnet_id = azurerm_subnet.agw.id

  backend_pools = [
    {
      name  = "app-backend"
      fqdns = ["myapp-dev.azurewebsites.net"]
    }
  ]

  backend_http_settings = [
    {
      name     = "http-settings"
      port     = 80
      protocol = "Http"
    }
  ]

  listeners = [
    {
      name               = "http-listener"
      frontend_port_name = "port-80"
      protocol           = "Http"
    }
  ]

  routing_rules = [
    {
      name               = "http-rule"
      listener_name      = "http-listener"
      backend_pool_name  = "app-backend"
      http_settings_name = "http-settings"
      priority           = 100
    }
  ]

  tags = {
    Environment = "dev"
  }
}

########################################
# WAF_v2 with HTTPS termination -- production
########################################

module "agw_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  sku_name = "WAF_v2"
  sku_tier = "WAF_v2"
  zones    = ["1", "2", "3"]  # Zone-redundant

  autoscale_min_capacity = 1
  autoscale_max_capacity = 10

  subnet_id = azurerm_subnet.agw.id

  waf_enabled          = true
  waf_mode             = "Prevention"
  waf_rule_set_version = "3.2"

  # TLS cert pulled from Key Vault
  managed_identity_ids = [azurerm_user_assigned_identity.agw.id]
  ssl_certificates = [
    {
      name                = "myapp-cert"
      key_vault_secret_id = azurerm_key_vault_certificate.myapp.secret_id
    }
  ]

  backend_pools = [
    {
      name  = "aks-backend"
      fqdns = ["myapp-internal.eastus.cloudapp.azure.com"]
    }
  ]

  backend_http_settings = [
    {
      name            = "https-settings"
      port            = 443
      protocol        = "Https"
      request_timeout = 60
    }
  ]

  listeners = [
    {
      name                 = "https-listener"
      frontend_port_name   = "port-443"
      protocol             = "Https"
      host_names           = ["app.example.com"]
      ssl_certificate_name = "myapp-cert"
    }
  ]

  routing_rules = [
    {
      name               = "https-rule"
      listener_name      = "https-listener"
      backend_pool_name  = "aks-backend"
      http_settings_name = "https-settings"
      priority           = 100
    }
  ]

  log_analytics_workspace_id = module.law.workspace_id

  tags = {
    Environment = "production"
    CostCenter  = "platform-101"
  }
}

########################################
# Dedicated AGW subnet (required -- cannot share with other resources)
########################################

resource "azurerm_subnet" "agw" {
  name                 = "myapp-prod-agw-subnet"
  resource_group_name  = azurerm_resource_group.example.name
  virtual_network_name = module.vnet.vnet_name
  address_prefixes     = ["10.0.3.0/24"]
}
