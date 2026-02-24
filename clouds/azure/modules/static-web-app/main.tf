########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure Static Web Apps:
#   Free tier:             $0/mo
#     - 100 GB bandwidth
#     - 0.5 GB storage
#     - Custom domains: 2 (no wildcard)
#     - No SLA
#
#   Standard tier:         ~$9/mo per app
#     - 100 GB bandwidth (overage: $0.20/GB)
#     - 0.5 GB storage (overage: $0.25/GB/mo)
#     - Custom domains: unlimited + wildcard subdomains
#     - SLA: 99.95%
#     - Private endpoints (preview)
#
# Typical dev (Free):         $0/mo
# Typical prod (Standard):    ~$9/mo
# High-traffic (Standard):    ~$9 + bandwidth overage
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "static-web-app"
  })
}

########################################
# Static Web App
########################################

resource "azurerm_static_web_app" "this" {
  name                = "${var.name_prefix}-swa"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku_tier = var.sku_tier
  sku_size = var.sku_tier # sku_size mirrors sku_tier for Static Web Apps

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-swa"
  })
}

########################################
# Custom Domains
########################################

resource "azurerm_static_web_app_custom_domain" "this" {
  for_each = { for d in var.custom_domains : d.domain_name => d }

  static_web_app_id = azurerm_static_web_app.this.id
  domain_name       = each.value.domain_name
  validation_type   = each.value.validation_type
}
