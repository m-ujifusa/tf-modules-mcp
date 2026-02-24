########################################
# NAT Gateway Module -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo  | Use case                                 |
# |----------------------------------------|----------|------------------------------------------|
# | Single IP, no zones (dev)              | ~$35     | Dev/test outbound internet access        |
# | Single IP, zonal (prod single-zone)    | ~$35     | Production single-AZ workload            |
# | 2 IPs, zonal (prod high-SNAT)          | ~$38     | High-volume outbound, many connections   |
#

########################################
# Dev -- single IP, no zone pinning
########################################

module "nat_dev" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  public_ip_count = 1
  idle_timeout    = 4
  zones           = []

  subnet_ids = module.vnet.private_subnet_ids

  tags = {
    Environment = "dev"
  }
}

########################################
# Production -- zonal, single IP
########################################

module "nat_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  public_ip_count = 1
  idle_timeout    = 10
  zones           = ["1"] # Pin to zone 1 to match zonal resources

  subnet_ids = module.vnet.private_subnet_ids

  tags = {
    Environment = "production"
    CostCenter  = "networking-123"
  }
}

########################################
# High-SNAT -- 2 IPs for high-volume outbound
########################################

module "nat_high_snat" {
  source = "../"

  name_prefix         = "myapp-prod-highsnat"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  # 2 IPs = 129,024 SNAT ports for outbound connections
  public_ip_count = 2
  idle_timeout    = 30
  zones           = ["1"]

  subnet_ids = concat(
    module.vnet.private_subnet_ids,
    module.vnet.app_subnet_ids
  )

  tags = {
    Environment = "production"
    CostCenter  = "networking-123"
  }
}
