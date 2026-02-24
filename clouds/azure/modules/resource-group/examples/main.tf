########################################
# Resource Group Module -- Example Configurations
########################################
#
# Resource groups are free. All costs come from resources deployed inside them.
#

########################################
# Minimal -- no lock
########################################
# Suitable for dev/test environments where you want to tear things down freely.

module "rg_dev" {
  source = "../"

  name_prefix = "myapp-dev"
  location    = "eastus"

  tags = {
    Environment = "dev"
    Team        = "platform"
  }
}

########################################
# Production -- CanNotDelete lock
########################################
# Prevents accidental deletion while still allowing resource modifications.
# Recommended for all production resource groups.

module "rg_prod" {
  source = "../"

  name_prefix = "myapp-prod"
  location    = "eastus"
  lock_level  = "CanNotDelete"
  lock_notes  = "Production resource group — remove lock before destroying."

  tags = {
    Environment = "production"
    Team        = "platform"
    CostCenter  = "eng-123"
  }
}

########################################
# Strict compliance -- ReadOnly lock
########################################
# Prevents any modifications outside of Terraform (or approved pipelines).
# Use when you need strict change control.

module "rg_strict" {
  source = "../"

  name_prefix = "myapp-compliance"
  location    = "eastus2"
  lock_level  = "ReadOnly"
  lock_notes  = "Compliance environment — all changes must go through the Terraform pipeline."

  tags = {
    Environment  = "production"
    Compliance   = "pci-dss"
    CostCenter   = "security-456"
  }
}

########################################
# Outputs for use in downstream modules
########################################
# Pass these to other modules that require resource_group_name and location.

output "resource_group_name" {
  value = module.rg_prod.resource_group_name
}

output "location" {
  value = module.rg_prod.location
}
