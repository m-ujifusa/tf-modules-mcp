########################################
# Route 53 Hosted Zone -- Example Configurations
########################################
#
# | Configuration                  | Cost/mo | Use case                        |
# |--------------------------------|---------|---------------------------------|
# | Public zone only               | $0.50   | External DNS                    |
# | Private zone only              | $0.50   | Internal service discovery      |
# | Public + private split-horizon | $1.00   | Different internal/external DNS |
#

########################################
# Public Zone -- External-facing domain
########################################

module "dns_public" {
  source = "../"

  name_prefix = "myapp"
  domain_name = "example.com"

  create_public_zone  = true
  create_private_zone = false

  tags = {
    Environment = "production"
  }
}

# Delegate to these name servers from your registrar
output "name_servers" {
  value = module.dns_public.public_zone_name_servers
}

########################################
# Private Zone -- Internal service discovery
########################################

module "dns_private" {
  source = "../"

  name_prefix = "myapp-internal"
  domain_name = "internal.example.com"

  create_public_zone  = false
  create_private_zone = true

  private_vpc_ids = [
    module.vpc_primary.vpc_id,
    module.vpc_secondary.vpc_id,  # Additional VPC association
  ]

  tags = {
    Environment = "production"
  }
}

########################################
# Split-Horizon -- Public + private zones for same domain
########################################

module "dns_split" {
  source = "../"

  name_prefix = "myapp-split"
  domain_name = "example.com"

  create_public_zone  = true
  create_private_zone = true

  private_vpc_ids = [module.vpc.vpc_id]

  # Health check on public ALB
  health_checks = [
    {
      name          = "api-health"
      fqdn          = "api.example.com"
      port          = 443
      type          = "HTTPS"
      resource_path = "/health"
    }
  ]

  tags = {
    Environment = "production"
    CostCenter  = "platform"
  }
}
