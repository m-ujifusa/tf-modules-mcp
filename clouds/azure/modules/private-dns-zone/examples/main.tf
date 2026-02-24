########################################
# Private DNS Zone Module -- Example Configurations
########################################
#
# | Configuration                    | Cost/mo    | Use case                               |
# |----------------------------------|------------|----------------------------------------|
# | 1 zone, no records               | ~$0.50     | Base private endpoint zone             |
# | 5 zones + VNet links             | ~$2.50     | Full private endpoint coverage         |
# | Custom domain + A records        | ~$0.50     | Internal service discovery             |
#

########################################
# Azure Blob Storage private endpoint zone
########################################
# Required when using private endpoints for Azure Storage Blob.

module "dns_blob" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name

  zone_name = "privatelink.blob.core.windows.net"

  vnet_links = [
    {
      name    = "myapp-prod-vnet-link"
      vnet_id = module.vnet.vnet_id
    }
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# Azure SQL private endpoint zone
########################################

module "dns_sql" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name

  zone_name = "privatelink.database.windows.net"

  vnet_links = [
    {
      name    = "myapp-prod-vnet-link"
      vnet_id = module.vnet.vnet_id
    }
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# Custom internal domain with auto-registration
########################################
# VM hostnames in the linked VNet are automatically registered as A records.
# Only one zone per VNet can use auto_registration.

module "dns_internal" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name

  zone_name = "internal.myapp.com"

  vnet_links = [
    {
      name              = "myapp-prod-vnet-link"
      vnet_id           = module.vnet.vnet_id
      auto_registration = true
    }
  ]

  # Static A records for fixed internal services
  a_records = [
    {
      name    = "database"
      records = ["10.0.20.10"]
      ttl     = 300
    },
    {
      name    = "cache"
      records = ["10.0.20.11"]
      ttl     = 300
    }
  ]

  # CNAME for an internal alias
  cname_records = [
    {
      name   = "api"
      record = "myapp-prod-apim.internal.myapp.com"
      ttl    = 300
    }
  ]

  tags = {
    Environment = "production"
  }
}
