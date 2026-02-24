########################################
# Estimated Monthly Costs (East US)
########################################
#
# Network Security Group:    Free
# NSG Rules:                 Free (up to 1,000 rules per NSG)
# NSG Flow Logs:             $0.006/GB ingested (requires Storage Account)
#
# Typical dev:   $0/mo (NSG + rules are free)
# Typical prod:  $0/mo (add flow log storage costs if enabled)
#
# Note: NSGs are free; costs arise from associated diagnostic
# storage or Log Analytics workspace ingestion.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "network-security-group"
  })
}

########################################
# Network Security Group
########################################

resource "azurerm_network_security_group" "this" {
  name                = "${var.name_prefix}-nsg"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nsg"
  })
}

########################################
# Security Rules
########################################

resource "azurerm_network_security_rule" "this" {
  for_each = { for rule in var.security_rules : rule.name => rule }

  name                        = each.value.name
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.this.name

  priority  = each.value.priority
  direction = each.value.direction
  access    = each.value.access
  protocol  = each.value.protocol

  source_port_range      = each.value.source_port_range
  destination_port_range = each.value.destination_port_range
  destination_port_ranges = each.value.destination_port_ranges

  source_address_prefix      = each.value.source_address_prefix
  destination_address_prefix = each.value.destination_address_prefix

  description = each.value.description
}

########################################
# Subnet Associations
########################################

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = toset(var.subnet_ids)

  subnet_id                 = each.value
  network_security_group_id = azurerm_network_security_group.this.id
}
