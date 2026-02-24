########################################
# Transit Gateway -- Example Configurations
########################################
#
# | Configuration                        | Cost/mo  | Use case                        |
# |--------------------------------------|----------|---------------------------------|
# | 2 VPC attachments, flat routing      | ~$72     | Dev + Prod connectivity         |
# | 3 VPCs, segmented route tables       | ~$108    | Prod/Dev/Shared isolation       |
# | 3 VPCs + cross-account RAM share     | ~$144    | Multi-account organization      |
#

########################################
# Simple Hub-and-Spoke -- 2 VPCs
########################################

module "tgw" {
  source = "../"

  name_prefix = "myorg"

  vpc_attachments = [
    {
      name       = "prod"
      vpc_id     = module.vpc_prod.vpc_id
      subnet_ids = module.vpc_prod.private_subnet_ids
    },
    {
      name       = "dev"
      vpc_id     = module.vpc_dev.vpc_id
      subnet_ids = module.vpc_dev.private_subnet_ids
    }
  ]

  tags = { Environment = "shared" }
}

# Add TGW route in each VPC's route tables
resource "aws_route" "prod_to_dev" {
  route_table_id         = module.vpc_prod.private_route_table_ids[0]
  destination_cidr_block = "10.1.0.0/16"  # dev VPC CIDR
  transit_gateway_id     = module.tgw.tgw_id
}

resource "aws_route" "dev_to_prod" {
  route_table_id         = module.vpc_dev.private_route_table_ids[0]
  destination_cidr_block = "10.0.0.0/16"  # prod VPC CIDR
  transit_gateway_id     = module.tgw.tgw_id
}

########################################
# Segmented -- Prod, Dev, Shared Services
########################################

module "tgw_segmented" {
  source = "../"

  name_prefix = "myorg"

  # Disable default association/propagation — manage manually
  default_route_table_association = false
  default_route_table_propagation = false

  vpc_attachments = [
    {
      name                          = "prod"
      vpc_id                        = module.vpc_prod.vpc_id
      subnet_ids                    = module.vpc_prod.private_subnet_ids
      associate_default_route_table = false
      propagate_default_route_table = false
    },
    {
      name                          = "dev"
      vpc_id                        = module.vpc_dev.vpc_id
      subnet_ids                    = module.vpc_dev.private_subnet_ids
      associate_default_route_table = false
      propagate_default_route_table = false
    },
    {
      name                          = "shared"
      vpc_id                        = module.vpc_shared.vpc_id
      subnet_ids                    = module.vpc_shared.private_subnet_ids
      associate_default_route_table = false
      propagate_default_route_table = false
    }
  ]

  # Separate route tables per environment
  route_table_names = ["prod", "dev", "shared"]

  # Prod and dev both see shared services; prod and dev cannot see each other
  route_table_associations = [
    { attachment = "prod",   route_table = "prod" },
    { attachment = "dev",    route_table = "dev" },
    { attachment = "shared", route_table = "shared" },
  ]

  route_table_propagations = [
    # Prod route table: prod VPC + shared services
    { attachment = "prod",   route_table = "prod" },
    { attachment = "shared", route_table = "prod" },
    # Dev route table: dev VPC + shared services
    { attachment = "dev",    route_table = "dev" },
    { attachment = "shared", route_table = "dev" },
    # Shared route table: all VPCs (shared can reach everyone)
    { attachment = "prod",   route_table = "shared" },
    { attachment = "dev",    route_table = "shared" },
    { attachment = "shared", route_table = "shared" },
  ]

  tags = { Environment = "shared" }
}

########################################
# Cross-Account Share via RAM
########################################

module "tgw_shared" {
  source = "../"

  name_prefix = "myorg"

  vpc_attachments = [
    {
      name       = "network"
      vpc_id     = module.vpc_network.vpc_id
      subnet_ids = module.vpc_network.private_subnet_ids
    }
  ]

  # Share TGW with other accounts in the organization
  share_with_principals = [
    "arn:aws:organizations::123456789012:organization/o-xxxxxxxxxxxx",
  ]

  allow_external_principals = false

  tags = { Environment = "shared-services" }
}
