########################################
# Estimated Monthly Costs (all regions)
########################################
#
# Private DNS Zone:      $0.50/zone/mo (first 25 zones), $0.10/zone/mo after
# DNS Queries:           $0.40 per million queries (first billion)
# VNet Links:            Free
#
# Typical small env (1-3 zones, low query volume): $0.50-$1.50/mo
# Typical production (5-10 zones):                 $2.50-$5.00/mo + query costs
#
# Common private DNS zone names:
#   privatelink.blob.core.windows.net     -- Azure Blob Storage private endpoints
#   privatelink.database.windows.net      -- Azure SQL private endpoints
#   privatelink.vaultcore.azure.net       -- Key Vault private endpoints
#   privatelink.azurecr.io                -- Azure Container Registry
#   internal.example.com                  -- Custom internal domain
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "private-dns-zone"
  })
}

########################################
# Private DNS Zone
########################################

resource "azurerm_private_dns_zone" "this" {
  name                = var.zone_name
  resource_group_name = var.resource_group_name

  tags = merge(local.common_tags, {
    Name = var.zone_name
  })
}

########################################
# VNet Links
########################################
#
# Links associate the private DNS zone with one or more VNets so that
# resources in those VNets can resolve the zone's records.
#
# auto_registration: When true, VMs in the linked VNet automatically get
# DNS A records created and deleted as they start/stop. Only supported for
# a single zone per VNet. For private endpoint zones, set to false.
#

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = { for link in var.vnet_links : link.name => link }

  name                  = each.value.name
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.this.name
  virtual_network_id    = each.value.vnet_id
  registration_enabled  = each.value.auto_registration

  tags = merge(local.common_tags, {
    Name = each.value.name
  })
}

########################################
# A Records (optional static entries)
########################################

resource "azurerm_private_dns_a_record" "this" {
  for_each = { for r in var.a_records : r.name => r }

  name                = each.value.name
  zone_name           = azurerm_private_dns_zone.this.name
  resource_group_name = var.resource_group_name
  ttl                 = each.value.ttl
  records             = each.value.records

  tags = local.common_tags
}

########################################
# CNAME Records (optional static entries)
########################################

resource "azurerm_private_dns_cname_record" "this" {
  for_each = { for r in var.cname_records : r.name => r }

  name                = each.value.name
  zone_name           = azurerm_private_dns_zone.this.name
  resource_group_name = var.resource_group_name
  ttl                 = each.value.ttl
  record              = each.value.record

  tags = local.common_tags
}
