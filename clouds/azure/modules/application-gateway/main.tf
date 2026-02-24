########################################
# Estimated Monthly Costs (East US)
########################################
#
# Application Gateway v2 (WAF_v2 / Standard_v2):
#
# Fixed capacity (provisioned units):
#   Standard_v2, 1 CU:      ~$18.25/mo fixed + $0.008/CU-hr
#   WAF_v2, 1 CU:            ~$43.80/mo fixed + $0.014/CU-hr
#
# Autoscaling (0 min CUs):
#   Standard_v2:             ~$18.25/mo fixed + $0.008/CU-hr consumed
#   WAF_v2:                  ~$43.80/mo fixed + $0.014/CU-hr consumed
#
# Data processed:
#   $0.008/GB (Standard_v2) | $0.014/GB (WAF_v2)
#
# Public IP:                 $0.005/hr (~$3.65/mo)
#
# Examples:
#   Dev Standard_v2 autoscale (low traffic): ~$22/mo
#   Prod WAF_v2, 2 CUs:                     ~$50-60/mo
#   Prod WAF_v2, high traffic:              $60-200+/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "application-gateway"
  })
}

########################################
# Public IP
########################################

resource "azurerm_public_ip" "this" {
  name                = "${var.name_prefix}-agw-pip"
  resource_group_name = var.resource_group_name
  location            = var.location

  allocation_method = "Static"
  sku               = "Standard"
  zones             = var.zones

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-agw-pip"
  })
}

########################################
# Application Gateway
########################################

resource "azurerm_application_gateway" "this" {
  name                = "${var.name_prefix}-agw"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku {
    name = var.sku_name
    tier = var.sku_tier
  }

  autoscale_configuration {
    min_capacity = var.autoscale_min_capacity
    max_capacity = var.autoscale_max_capacity
  }

  zones = var.zones

  gateway_ip_configuration {
    name      = "gateway-ip-config"
    subnet_id = var.subnet_id
  }

  frontend_ip_configuration {
    name                 = "public-frontend"
    public_ip_address_id = azurerm_public_ip.this.id
  }

  dynamic "frontend_ip_configuration" {
    for_each = var.private_ip_address != null ? [1] : []

    content {
      name                          = "private-frontend"
      subnet_id                     = var.subnet_id
      private_ip_address            = var.private_ip_address
      private_ip_address_allocation = "Static"
    }
  }

  frontend_port {
    name = "port-80"
    port = 80
  }

  frontend_port {
    name = "port-443"
    port = 443
  }

  dynamic "ssl_certificate" {
    for_each = { for c in var.ssl_certificates : c.name => c }

    content {
      name                = ssl_certificate.value.name
      key_vault_secret_id = ssl_certificate.value.key_vault_secret_id
    }
  }

  dynamic "backend_address_pool" {
    for_each = { for p in var.backend_pools : p.name => p }

    content {
      name         = backend_address_pool.value.name
      ip_addresses = backend_address_pool.value.ip_addresses
      fqdns        = backend_address_pool.value.fqdns
    }
  }

  dynamic "backend_http_settings" {
    for_each = { for s in var.backend_http_settings : s.name => s }

    content {
      name                  = backend_http_settings.value.name
      cookie_based_affinity = backend_http_settings.value.cookie_based_affinity
      port                  = backend_http_settings.value.port
      protocol              = backend_http_settings.value.protocol
      request_timeout       = backend_http_settings.value.request_timeout
    }
  }

  dynamic "http_listener" {
    for_each = { for l in var.listeners : l.name => l }

    content {
      name                           = http_listener.value.name
      frontend_ip_configuration_name = http_listener.value.frontend_ip_configuration_name
      frontend_port_name             = http_listener.value.frontend_port_name
      protocol                       = http_listener.value.protocol
      host_names                     = http_listener.value.host_names
      ssl_certificate_name           = http_listener.value.ssl_certificate_name
    }
  }

  dynamic "request_routing_rule" {
    for_each = { for r in var.routing_rules : r.name => r }

    content {
      name                       = request_routing_rule.value.name
      rule_type                  = request_routing_rule.value.rule_type
      http_listener_name         = request_routing_rule.value.listener_name
      backend_address_pool_name  = request_routing_rule.value.backend_pool_name
      backend_http_settings_name = request_routing_rule.value.http_settings_name
      priority                   = request_routing_rule.value.priority
    }
  }

  dynamic "waf_configuration" {
    for_each = var.sku_tier == "WAF_v2" ? [1] : []

    content {
      enabled          = var.waf_enabled
      firewall_mode    = var.waf_mode
      rule_set_type    = "OWASP"
      rule_set_version = var.waf_rule_set_version
    }
  }

  identity {
    type         = "UserAssigned"
    identity_ids = var.managed_identity_ids
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-agw"
  })
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-agw-diag"
  target_resource_id         = azurerm_application_gateway.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "ApplicationGatewayAccessLog"
  }

  enabled_log {
    category = "ApplicationGatewayPerformanceLog"
  }

  enabled_log {
    category = "ApplicationGatewayFirewallLog"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
