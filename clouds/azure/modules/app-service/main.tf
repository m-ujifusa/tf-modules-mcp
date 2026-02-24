########################################
# Estimated Monthly Costs (East US)
########################################
#
# App Service Plan:
#   Free F1 (1 GB RAM, shared):       $0/mo (dev only, 60 min/day compute)
#   Basic B1 (1.75 GB RAM):           ~$13/mo
#   Standard S1 (1.75 GB RAM):        ~$56/mo
#   Premium P1v3 (8 GB RAM):          ~$124/mo
#   Premium P2v3 (16 GB RAM):         ~$248/mo
#
# Zone-balancing (Premium plans):
#   Minimum 3 instances required:     3x instance cost
#
# VNet integration:                   Free (included with Standard+)
# Custom domains:                     Free
# SSL certificates:                   Free (managed certs)
#
# Typical dev (B1):                   ~$13/mo
# Typical prod (P1v3, no zone):       ~$124/mo
# HA prod (P1v3, zone-balanced x3):   ~$372/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "app-service"
  })

  # Zone balancing is only available on Premium plans (sku starts with "P")
  zone_balancing = startswith(var.sku_name, "P")

  # always_on is not supported on Free (F1) or Shared (D1) SKUs
  always_on = !contains(["F1", "D1"], var.sku_name)
}

########################################
# App Service Plan
########################################

resource "azurerm_service_plan" "this" {
  name                = "${var.name_prefix}-plan"
  resource_group_name = var.resource_group_name
  location            = var.location

  os_type  = var.os_type
  sku_name = var.sku_name

  zone_balancing_enabled = local.zone_balancing

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-plan"
  })
}

########################################
# Linux Web App
########################################

resource "azurerm_linux_web_app" "this" {
  count = var.os_type == "Linux" ? 1 : 0

  name                = "${var.name_prefix}-app"
  resource_group_name = var.resource_group_name
  location            = var.location

  service_plan_id = azurerm_service_plan.this.id

  https_only = true

  # VNet integration (Standard+ plans only)
  virtual_network_subnet_id = var.vnet_integration_subnet_id

  site_config {
    always_on         = local.always_on
    http2_enabled     = true
    minimum_tls_version = "1.2"

    dynamic "application_stack" {
      for_each = var.runtime != null ? [var.runtime] : []

      content {
        python_version = application_stack.value.type == "PYTHON" ? application_stack.value.version : null
        node_version   = application_stack.value.type == "NODE" ? application_stack.value.version : null
        dotnet_version = application_stack.value.type == "DOTNETCORE" ? application_stack.value.version : null
        java_version   = application_stack.value.type == "JAVA" ? application_stack.value.version : null
        ruby_version   = application_stack.value.type == "RUBY" ? application_stack.value.version : null
        php_version    = application_stack.value.type == "PHP" ? application_stack.value.version : null
      }
    }
  }

  app_settings = var.app_settings

  identity {
    type = "SystemAssigned"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-app"
  })
}

########################################
# Windows Web App
########################################

resource "azurerm_windows_web_app" "this" {
  count = var.os_type == "Windows" ? 1 : 0

  name                = "${var.name_prefix}-app"
  resource_group_name = var.resource_group_name
  location            = var.location

  service_plan_id = azurerm_service_plan.this.id

  https_only = true

  virtual_network_subnet_id = var.vnet_integration_subnet_id

  site_config {
    always_on           = local.always_on
    http2_enabled       = true
    minimum_tls_version = "1.2"

    dynamic "application_stack" {
      for_each = var.runtime != null ? [var.runtime] : []

      content {
        dotnet_version = application_stack.value.type == "DOTNET" ? application_stack.value.version : null
        node_version   = application_stack.value.type == "NODE" ? application_stack.value.version : null
        php_version    = application_stack.value.type == "PHP" ? application_stack.value.version : null
        java_version   = application_stack.value.type == "JAVA" ? application_stack.value.version : null
      }
    }
  }

  app_settings = var.app_settings

  identity {
    type = "SystemAssigned"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-app"
  })
}

########################################
# Custom Hostname Bindings
########################################

resource "azurerm_app_service_custom_hostname_binding" "this" {
  for_each = toset(var.custom_hostnames)

  hostname            = each.value
  app_service_name    = var.os_type == "Linux" ? azurerm_linux_web_app.this[0].name : azurerm_windows_web_app.this[0].name
  resource_group_name = var.resource_group_name
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-app-diag"
  target_resource_id         = var.os_type == "Linux" ? azurerm_linux_web_app.this[0].id : azurerm_windows_web_app.this[0].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AppServiceHTTPLogs"
  }

  enabled_log {
    category = "AppServiceConsoleLogs"
  }

  enabled_log {
    category = "AppServiceAppLogs"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
