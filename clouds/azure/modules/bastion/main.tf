########################################
# Estimated Monthly Costs (East US)
########################################
#
# Azure Bastion:
#   Basic SKU:             $0.19/hr (~$136.80/mo)
#   Standard SKU:          $0.29/hr (~$208.80/mo) + $0.01/user/hr for scale units
#   Developer SKU:         Free (limited features, no SLA)
#
# Public IP (Standard):
#   Per IP:                $0.004/hr (~$2.88/mo)
#
# Typical dev (Developer SKU):         $0/mo + public IP ~$3/mo
# Typical prod (Standard SKU):         ~$212/mo
# Minimal prod (Basic SKU):            ~$140/mo
#
# Note: The subnet named "AzureBastionSubnet" must be at least /26 (64 addresses).
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "bastion"
  })
}

########################################
# Public IP
########################################

resource "azurerm_public_ip" "this" {
  name                = "${var.name_prefix}-bastion-ip"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku               = "Standard"
  allocation_method = "Static"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-bastion-ip"
  })
}

########################################
# Azure Bastion Host
#
# IMPORTANT: subnet_id must reference a subnet named "AzureBastionSubnet"
# with a minimum /26 address space (64 IPs). Smaller subnets will fail.
########################################

resource "azurerm_bastion_host" "this" {
  name                = "${var.name_prefix}-bastion"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku = var.sku

  # Standard/Premium features (ignored for Basic/Developer)
  tunneling_enabled      = var.sku == "Standard" ? var.tunneling_enabled : null
  file_copy_enabled      = var.sku == "Standard" ? var.file_copy_enabled : null
  copy_paste_enabled     = var.copy_paste_enabled
  shareable_link_enabled = var.sku == "Standard" ? var.shareable_link_enabled : null

  ip_configuration {
    name                 = "configuration"
    subnet_id            = var.subnet_id
    public_ip_address_id = azurerm_public_ip.this.id
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-bastion"
  })
}
