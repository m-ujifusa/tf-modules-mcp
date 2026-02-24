########################################
# Estimated Monthly Costs (East US)
########################################
#
# NAT Gateway:
#   Gateway:               $0.045/hr (~$32.40/mo)
#   Data processed:        $0.045/GB
#
# Public IP (Standard):
#   Per IP:                $0.004/hr (~$2.88/mo each)
#   2 IPs:                 ~$5.76/mo
#
# Typical dev (1 IP, low traffic):     ~$35/mo
# Typical prod (2 IPs, 100 GB/mo):     ~$42.66/mo
# HA prod (2 IPs + zonal, 500 GB/mo):  ~$60/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "nat-gateway"
  })

  # Build a map of index -> count for public IP for_each
  public_ip_keys = toset([for i in range(var.public_ip_count) : tostring(i)])
}

########################################
# Public IPs
########################################

resource "azurerm_public_ip" "this" {
  for_each = local.public_ip_keys

  name                = "${var.name_prefix}-nat-ip-${each.key}"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku               = "Standard"
  allocation_method = "Static"
  zones             = var.zones

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nat-ip-${each.key}"
  })
}

########################################
# NAT Gateway
########################################

resource "azurerm_nat_gateway" "this" {
  name                    = "${var.name_prefix}-nat"
  resource_group_name     = var.resource_group_name
  location                = var.location

  sku_name                = "Standard"
  idle_timeout_in_minutes = var.idle_timeout
  zones                   = var.zones

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-nat"
  })
}

########################################
# Public IP Associations
########################################

resource "azurerm_nat_gateway_public_ip_association" "this" {
  for_each = local.public_ip_keys

  nat_gateway_id       = azurerm_nat_gateway.this.id
  public_ip_address_id = azurerm_public_ip.this[each.key].id
}

########################################
# Subnet Associations
########################################

resource "azurerm_subnet_nat_gateway_association" "this" {
  for_each = toset(var.subnet_ids)

  subnet_id      = each.value
  nat_gateway_id = azurerm_nat_gateway.this.id
}
