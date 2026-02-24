########################################
# Estimated Monthly Costs (East US)
########################################
#
# VNet, subnets, route tables, NSGs: Free
#
# NAT Gateway ($0.045/hr + $0.045/GB processed):
#   No NAT:          $0/mo        -- testing, public-only workloads
#   Single NAT:     ~$36/mo fixed -- dev/staging, side projects, cost-conscious
#   Zone-redundant: ~$36/mo fixed -- production (same price, built-in zone redundancy)
#
# Public IP ($0.005/hr per IP):
#   Per NAT Gateway IP: ~$3.60/mo
#
# NSG Flow Logs:
#   Storage:         ~$0.018/GB/mo (Hot tier)
#   Traffic Analytics: ~$2.76/GB processed (if enabled)
#   Typical small env: $5-15/mo | Production: $20-100+/mo depending on traffic
#
# Cross-zone data transfer within a region: Free (unlike AWS)
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "vnet"
  })
}

########################################
# Virtual Network
########################################

resource "azurerm_virtual_network" "this" {
  name                = "${var.name_prefix}-vnet"
  resource_group_name = var.resource_group_name
  location            = var.location

  address_space = var.address_space

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-vnet"
  })
}

########################################
# Public Subnets
########################################

resource "azurerm_subnet" "public" {
  count = length(var.public_subnet_prefixes)

  name                 = "${var.name_prefix}-public-${count.index + 1}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name

  address_prefixes = [var.public_subnet_prefixes[count.index]]
}

resource "azurerm_network_security_group" "public" {
  count = length(var.public_subnet_prefixes) > 0 ? 1 : 0

  name                = "${var.name_prefix}-public-nsg"
  resource_group_name = var.resource_group_name
  location            = var.location

  # Allow inbound HTTP/HTTPS from internet (typical for load balancers)
  security_rule {
    name                       = "AllowHTTPInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-public-nsg"
  })
}

resource "azurerm_subnet_network_security_group_association" "public" {
  count = length(var.public_subnet_prefixes)

  subnet_id                 = azurerm_subnet.public[count.index].id
  network_security_group_id = azurerm_network_security_group.public[0].id
}

########################################
# NAT Gateway (0 or 1, zone-redundant)
########################################
#
# Azure NAT Gateway is zone-redundant by default when using a Standard
# SKU public IP -- no need for multiple NATs like AWS.
#
# Option 1: No NAT (enable_nat_gateway = false)
#   - Private subnets have no outbound internet
#   - Use for: testing, air-gapped workloads, or service endpoint-only access
#
# Option 2: NAT Gateway (enable_nat_gateway = true)
#   - All associated private subnets route outbound through the NAT
#   - Pro: zone-redundant, no cross-AZ cost concerns
#   - Cost: ~$36/mo fixed + $3.60/mo for public IP + $0.045/GB processed
#

resource "azurerm_public_ip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0

  name                = "${var.name_prefix}-nat-pip"
  resource_group_name = var.resource_group_name
  location            = var.location

  allocation_method = "Static"
  sku               = "Standard"
  zones             = var.nat_gateway_zones

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nat-pip"
  })
}

resource "azurerm_nat_gateway" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  name                    = "${var.name_prefix}-nat"
  resource_group_name     = var.resource_group_name
  location                = var.location
  sku_name                = "Standard"
  idle_timeout_in_minutes = var.nat_idle_timeout_minutes
  zones                   = var.nat_gateway_zones

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nat"
  })
}

resource "azurerm_nat_gateway_public_ip_association" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  nat_gateway_id       = azurerm_nat_gateway.this[0].id
  public_ip_address_id = azurerm_public_ip.nat[0].id
}

resource "azurerm_subnet_nat_gateway_association" "private" {
  count = var.enable_nat_gateway ? length(var.private_subnet_prefixes) : 0

  subnet_id      = azurerm_subnet.private[count.index].id
  nat_gateway_id = azurerm_nat_gateway.this[0].id
}

########################################
# Private Subnets
########################################

resource "azurerm_subnet" "private" {
  count = length(var.private_subnet_prefixes)

  name                 = "${var.name_prefix}-private-${count.index + 1}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name

  address_prefixes = [var.private_subnet_prefixes[count.index]]

  dynamic "delegation" {
    for_each = var.private_subnet_delegations

    content {
      name = delegation.value.name

      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }
}

resource "azurerm_network_security_group" "private" {
  count = length(var.private_subnet_prefixes) > 0 ? 1 : 0

  name                = "${var.name_prefix}-private-nsg"
  resource_group_name = var.resource_group_name
  location            = var.location

  # Deny all inbound from internet (private subnets should not receive internet traffic)
  security_rule {
    name                       = "DenyInternetInbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-private-nsg"
  })
}

resource "azurerm_subnet_network_security_group_association" "private" {
  count = length(var.private_subnet_prefixes)

  subnet_id                 = azurerm_subnet.private[count.index].id
  network_security_group_id = azurerm_network_security_group.private[0].id
}

########################################
# Database Subnets (isolated)
########################################

resource "azurerm_subnet" "database" {
  count = length(var.database_subnet_prefixes)

  name                 = "${var.name_prefix}-database-${count.index + 1}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name

  address_prefixes = [var.database_subnet_prefixes[count.index]]

  # Service endpoints for Azure SQL, Cosmos DB, Storage, Key Vault
  service_endpoints = var.database_service_endpoints
}

resource "azurerm_network_security_group" "database" {
  count = length(var.database_subnet_prefixes) > 0 ? 1 : 0

  name                = "${var.name_prefix}-database-nsg"
  resource_group_name = var.resource_group_name
  location            = var.location

  # Allow inbound from VNet only
  security_rule {
    name                       = "AllowVNetInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "*"
  }

  # Deny all other inbound
  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Deny internet outbound (isolated)
  security_rule {
    name                       = "DenyInternetOutbound"
    priority                   = 4096
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-database-nsg"
  })
}

resource "azurerm_subnet_network_security_group_association" "database" {
  count = length(var.database_subnet_prefixes)

  subnet_id                 = azurerm_subnet.database[count.index].id
  network_security_group_id = azurerm_network_security_group.database[0].id
}

########################################
# NSG Flow Logs
########################################

resource "azurerm_network_watcher_flow_log" "public" {
  count = var.enable_flow_logs && length(var.public_subnet_prefixes) > 0 ? 1 : 0

  name                 = "${var.name_prefix}-public-flow-log"
  network_watcher_name = var.network_watcher_name
  resource_group_name  = var.network_watcher_resource_group_name != null ? var.network_watcher_resource_group_name : var.resource_group_name
  location             = var.location

  network_security_group_id = azurerm_network_security_group.public[0].id
  storage_account_id        = var.flow_log_storage_account_id
  enabled                   = true

  retention_policy {
    enabled = true
    days    = var.flow_log_retention_days
  }

  dynamic "traffic_analytics" {
    for_each = var.flow_log_analytics_workspace_id != null ? [1] : []

    content {
      enabled               = true
      workspace_id          = var.flow_log_analytics_workspace_id
      workspace_region      = var.location
      workspace_resource_id = var.flow_log_analytics_workspace_resource_id
      interval_in_minutes   = var.flow_log_analytics_interval_minutes
    }
  }

  tags = local.common_tags
}

resource "azurerm_network_watcher_flow_log" "private" {
  count = var.enable_flow_logs && length(var.private_subnet_prefixes) > 0 ? 1 : 0

  name                 = "${var.name_prefix}-private-flow-log"
  network_watcher_name = var.network_watcher_name
  resource_group_name  = var.network_watcher_resource_group_name != null ? var.network_watcher_resource_group_name : var.resource_group_name
  location             = var.location

  network_security_group_id = azurerm_network_security_group.private[0].id
  storage_account_id        = var.flow_log_storage_account_id
  enabled                   = true

  retention_policy {
    enabled = true
    days    = var.flow_log_retention_days
  }

  dynamic "traffic_analytics" {
    for_each = var.flow_log_analytics_workspace_id != null ? [1] : []

    content {
      enabled               = true
      workspace_id          = var.flow_log_analytics_workspace_id
      workspace_region      = var.location
      workspace_resource_id = var.flow_log_analytics_workspace_resource_id
      interval_in_minutes   = var.flow_log_analytics_interval_minutes
    }
  }

  tags = local.common_tags
}

resource "azurerm_network_watcher_flow_log" "database" {
  count = var.enable_flow_logs && length(var.database_subnet_prefixes) > 0 ? 1 : 0

  name                 = "${var.name_prefix}-database-flow-log"
  network_watcher_name = var.network_watcher_name
  resource_group_name  = var.network_watcher_resource_group_name != null ? var.network_watcher_resource_group_name : var.resource_group_name
  location             = var.location

  network_security_group_id = azurerm_network_security_group.database[0].id
  storage_account_id        = var.flow_log_storage_account_id
  enabled                   = true

  retention_policy {
    enabled = true
    days    = var.flow_log_retention_days
  }

  dynamic "traffic_analytics" {
    for_each = var.flow_log_analytics_workspace_id != null ? [1] : []

    content {
      enabled               = true
      workspace_id          = var.flow_log_analytics_workspace_id
      workspace_region      = var.location
      workspace_resource_id = var.flow_log_analytics_workspace_resource_id
      interval_in_minutes   = var.flow_log_analytics_interval_minutes
    }
  }

  tags = local.common_tags
}
