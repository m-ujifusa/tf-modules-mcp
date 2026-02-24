########################################
# Network Security Group Module -- Example Configurations
########################################
#
# | Configuration                          | Cost/mo | Use case                                    |
# |----------------------------------------|---------|---------------------------------------------|
# | Empty NSG (default deny via Azure)     | $0      | Placeholder, rules added later              |
# | Web tier NSG (HTTP/HTTPS inbound)      | $0      | Public-facing app subnets                   |
# | App tier NSG (internal only)           | $0      | Private app subnets, deny all public        |
#

########################################
# Minimal -- empty NSG, no rules
########################################

module "nsg_minimal" {
  source = "../"

  name_prefix         = "myapp-dev"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  subnet_ids = module.vnet.private_subnet_ids

  tags = {
    Environment = "dev"
  }
}

########################################
# Web tier -- allow HTTPS inbound, deny all else
########################################

module "nsg_web" {
  source = "../"

  name_prefix         = "myapp-web"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  security_rules = [
    {
      name                       = "allow-https-inbound"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
      description                = "Allow HTTPS from internet"
    },
    {
      name                       = "allow-http-inbound"
      priority                   = 110
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "80"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
      description                = "Allow HTTP for redirect"
    },
    {
      name                       = "deny-all-inbound"
      priority                   = 4096
      direction                  = "Inbound"
      access                     = "Deny"
      protocol                   = "*"
      source_port_range          = "*"
      destination_port_range     = "*"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
      description                = "Deny all other inbound"
    }
  ]

  subnet_ids = module.vnet.public_subnet_ids

  tags = {
    Environment = "production"
    Tier        = "web"
  }
}

########################################
# App tier -- allow from web subnet only, deny public
########################################

module "nsg_app" {
  source = "../"

  name_prefix         = "myapp-app"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  security_rules = [
    {
      name                       = "allow-from-web-subnet"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_ranges    = ["8080", "8443"]
      source_address_prefix      = "10.0.1.0/24" # web subnet CIDR
      destination_address_prefix = "*"
      description                = "Allow from web tier"
    },
    {
      name                       = "allow-health-probe"
      priority                   = 110
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "8080"
      source_address_prefix      = "AzureLoadBalancer"
      destination_address_prefix = "*"
      description                = "Allow Azure LB health probes"
    }
  ]

  subnet_ids = module.vnet.private_subnet_ids

  tags = {
    Environment = "production"
    Tier        = "app"
  }
}
