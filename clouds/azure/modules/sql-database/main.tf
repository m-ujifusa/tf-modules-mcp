########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure SQL Database -- General Purpose (vCore model)
#
# Compute (General Purpose, provisioned):
#   1 vCore:    ~$124/mo
#   2 vCores:   ~$248/mo
#   4 vCores:   ~$497/mo
#   8 vCores:   ~$993/mo
#
# Compute (General Purpose, serverless -- autopause capable):
#   1-4 vCores: $0.000145/vCore-second (~$0-$124/mo depending on usage)
#   Autopause:  Billing stops after configurable idle period
#
# Storage (General Purpose):
#   $0.115/GB/mo (includes backups up to 1x DB size)
#
# Backup storage beyond 1x:
#   $0.05/GB/mo (LRS) | $0.10/GB/mo (RA-GRS)
#
# Private Endpoint: $0.01/hr (~$7.20/mo) + data
#
# Examples:
#   Dev/test serverless (1 vCore, autopaused):  ~$2-10/mo
#   Small prod (2 vCores, provisioned, 32 GB):  ~$252/mo
#   Mid prod (4 vCores, provisioned, 100 GB):   ~$509/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "sql-database"
  })
}

########################################
# SQL Server
########################################

resource "azurerm_mssql_server" "this" {
  name                = "${var.name_prefix}-sqlsrv"
  resource_group_name = var.resource_group_name
  location            = var.location
  version             = var.sql_version

  administrator_login          = var.administrator_login
  administrator_login_password = var.administrator_login_password

  # Azure AD-only auth (when entra_auth is enabled, SQL auth is disabled)
  azuread_administrator {
    login_username              = var.entra_admin_login
    object_id                   = var.entra_admin_object_id
    azuread_authentication_only = var.disable_sql_auth
  }

  public_network_access_enabled = var.enable_public_network_access

  minimum_tls_version = "1.2"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-sqlsrv"
  })
}

########################################
# Firewall Rules
########################################
#
# Only applied when public_network_access_enabled = true.
# For private endpoint setups, leave firewall_rules empty.
#

resource "azurerm_mssql_firewall_rule" "this" {
  for_each = { for r in var.firewall_rules : r.name => r }

  name             = each.value.name
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = each.value.start_ip
  end_ip_address   = each.value.end_ip
}

# Allow Azure services (e.g., App Service, Functions) when public access is on
resource "azurerm_mssql_firewall_rule" "azure_services" {
  count = var.allow_azure_services && var.enable_public_network_access ? 1 : 0

  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

########################################
# SQL Database
########################################

resource "azurerm_mssql_database" "this" {
  name      = "${var.name_prefix}-db"
  server_id = azurerm_mssql_server.this.id

  sku_name = var.sku_name
  collation = var.collation

  # Storage
  max_size_gb = var.max_size_gb

  # Serverless (only for GP_S_ SKUs)
  auto_pause_delay_in_minutes = var.sku_name != null && startswith(var.sku_name, "GP_S_") ? var.auto_pause_delay_minutes : null
  min_capacity                = var.sku_name != null && startswith(var.sku_name, "GP_S_") ? var.min_capacity : null

  # Backups
  geo_backup_enabled = var.enable_geo_backup

  dynamic "short_term_retention_policy" {
    for_each = var.pitr_backup_retention_days != null ? [1] : []

    content {
      retention_days           = var.pitr_backup_retention_days
      backup_interval_in_hours = var.pitr_backup_interval_hours
    }
  }

  dynamic "long_term_retention_policy" {
    for_each = var.ltr_weekly_retention != null || var.ltr_monthly_retention != null || var.ltr_yearly_retention != null ? [1] : []

    content {
      weekly_retention  = var.ltr_weekly_retention
      monthly_retention = var.ltr_monthly_retention
      yearly_retention  = var.ltr_yearly_retention
      week_of_year      = var.ltr_week_of_year
    }
  }

  # Threat detection
  threat_detection_policy {
    state                = var.enable_threat_detection ? "Enabled" : "Disabled"
    email_account_admins = var.enable_threat_detection
    email_addresses      = var.threat_detection_emails
    retention_days       = var.threat_detection_retention_days
    storage_endpoint           = var.threat_detection_storage_endpoint
    storage_account_access_key = var.threat_detection_storage_key
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-db"
  })
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-sql-diag"
  target_resource_id         = azurerm_mssql_database.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "SQLSecurityAuditEvents"
  }

  enabled_log {
    category = "QueryStoreRuntimeStatistics"
  }

  enabled_log {
    category = "QueryStoreWaitStatistics"
  }

  metric {
    category = "Basic"
    enabled  = true
  }
}

########################################
# Private Endpoint
########################################

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.name_prefix}-sql-pe"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name_prefix}-sql-psc"
    private_connection_resource_id = azurerm_mssql_server.this.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != null ? [1] : []

    content {
      name                 = "sql-dns-group"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }

  tags = local.common_tags
}
