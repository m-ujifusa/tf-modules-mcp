########################################
# Front Door Module -- Example Configurations
########################################
#
# | Configuration                               | Cost/mo     | Use case                               |
# |---------------------------------------------|-------------|----------------------------------------|
# | Standard, 1 endpoint, 1 TB traffic         | ~$122       | Global CDN + routing                   |
# | Premium, WAF + custom domain               | ~$345+ base | Public API, global app with security   |
#

########################################
# Standard -- single origin, custom domain
########################################

module "afd_standard" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name

  sku_name = "Standard_AzureFrontDoor"

  endpoints = [
    { name = "myapp-prod" }
  ]

  origin_groups = [
    {
      name                          = "app-origins"
      health_probe_path             = "/health"
      health_probe_protocol         = "Https"
      health_probe_interval_seconds = 100
    }
  ]

  origins = [
    {
      name              = "primary-app"
      origin_group_name = "app-origins"
      host_name         = "myapp-prod-agw.eastus.cloudapp.azure.com"
    }
  ]

  custom_domains = [
    {
      name      = "app-myapp-com"
      host_name = "app.myapp.com"
    }
  ]

  routes = [
    {
      name                   = "default-route"
      endpoint_name          = "myapp-prod"
      origin_group_name      = "app-origins"
      patterns_to_match      = ["/*"]
      https_redirect_enabled = true
      forwarding_protocol    = "HttpsOnly"
      link_to_default_domain = true
      custom_domain_names    = ["app-myapp-com"]
    }
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# Premium -- WAF + multi-origin failover
########################################

module "afd_premium" {
  source = "../"

  name_prefix         = "myapp-global"
  resource_group_name = azurerm_resource_group.example.name

  sku_name             = "Premium_AzureFrontDoor"
  enable_waf           = true
  waf_mode             = "Prevention"

  endpoints = [
    { name = "myapp-global" }
  ]

  origin_groups = [
    {
      name                          = "app-origins"
      health_probe_path             = "/health"
      health_probe_interval_seconds = 30
    }
  ]

  origins = [
    {
      name              = "eastus-primary"
      origin_group_name = "app-origins"
      host_name         = "myapp-eastus.azurewebsites.net"
      priority          = 1
      weight            = 1000
    },
    {
      name              = "westus-secondary"
      origin_group_name = "app-origins"
      host_name         = "myapp-westus.azurewebsites.net"
      priority          = 2
      weight            = 1000
    }
  ]

  custom_domains = [
    {
      name      = "api-myapp-com"
      host_name = "api.myapp.com"
    }
  ]

  routes = [
    {
      name                   = "api-route"
      endpoint_name          = "myapp-global"
      origin_group_name      = "app-origins"
      patterns_to_match      = ["/api/*"]
      https_redirect_enabled = true
      custom_domain_names    = ["api-myapp-com"]
    }
  ]

  log_analytics_workspace_id = module.law.workspace_id

  tags = {
    Environment = "production"
    CostCenter  = "platform-101"
  }
}
