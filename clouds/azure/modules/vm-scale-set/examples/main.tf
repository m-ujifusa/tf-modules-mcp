########################################
# VMSS Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (East US):
#
# | Config              | VM Size           | Priority | Count | Cost/mo  | Use Case                       |
# |---------------------|-------------------|----------|-------|----------|--------------------------------|
# | Bastion             | Standard_B2s      | Regular  | 1     | ~$34     | SSH jump box                   |
# | Dev web app         | Standard_D2s_v5   | Spot     | 2     | ~$32     | Staging, dev web apps          |
# | Prod web app        | Standard_D2s_v5   | Regular  | 3     | ~$222    | Standard production workloads  |
# | Spot workers        | Standard_D4s_v5   | Spot     | 2-10  | ~$56-280 | Batch processing, CI runners   |
#
# OS Disk: ~$4.05/instance (30 GB Premium_LRS). VMSS/autoscale: Free.
#

########################################
# Bastion Host -- ~$34/mo
########################################
# Minimal instance in a public subnet for SSH access.
# Single instance is fine -- if it dies the VMSS replaces it.
# No autoscaling needed for a bastion.

module "bastion" {
  source = "../"

  name_prefix         = "myapp-prod"
  vmss_name           = "bastion"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  subnet_id = module.vnet.public_subnet_ids[0]

  vm_size              = "Standard_B2s"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")

  os_disk_size_gb = 30
  os_disk_type    = "StandardSSD_LRS"

  instances          = 1
  enable_autoscaling = false

  ingress_rules = [{
    name                   = "AllowSSH"
    priority               = 100
    protocol               = "Tcp"
    destination_port_range = "22"
    source_address_prefix  = "203.0.113.0/24" # Replace with your IP
  }]

  tags = {
    Environment = "production"
    Role        = "bastion"
  }
}

########################################
# Dev Web App (Spot) -- ~$32/mo (2x Standard_D2s_v5 spot)
########################################
# Cost-optimized dev/staging environment using spot instances.
# ~80% cheaper than on-demand. Acceptable for non-critical workloads.

module "web_spot" {
  source = "../"

  name_prefix         = "myapp-dev"
  vmss_name           = "web"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  subnet_id = module.vnet.private_subnet_ids[0]

  vm_size              = "Standard_D2s_v5"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")
  custom_data          = filebase64("scripts/web-init.sh")

  os_disk_size_gb = 30

  priority        = "Spot"
  eviction_policy = "Deallocate"
  max_bid_price   = -1

  instances          = 2
  enable_autoscaling = true
  min_instances      = 1
  max_instances      = 4

  target_cpu_utilization = 70

  ingress_rules = [{
    name                   = "AllowHTTP"
    priority               = 100
    protocol               = "Tcp"
    destination_port_range = "8080"
    source_address_prefix  = "VirtualNetwork"
  }]

  tags = {
    Environment = "dev"
    Role        = "web"
  }
}

########################################
# Production Web App -- ~$222/mo (3x Standard_D2s_v5)
########################################
# On-demand instances across availability zones for production
# reliability. Zone-balanced for HA. Autoscaling for traffic spikes.
# Health probe from an Application Gateway or Load Balancer for
# automatic instance repair.

module "web_prod" {
  source = "../"

  name_prefix         = "myapp-prod"
  vmss_name           = "web"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  subnet_id = module.vnet.private_subnet_ids[0]

  vm_size              = "Standard_D2s_v5"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")
  custom_data          = filebase64("scripts/web-init.sh")

  os_disk_size_gb = 50
  os_disk_type    = "Premium_LRS"

  priority = "Regular"

  instances          = 3
  enable_autoscaling = true
  min_instances      = 2
  max_instances      = 8

  target_cpu_utilization = 60

  zones        = ["1", "2", "3"]
  upgrade_mode = "Rolling"

  health_probe_id = azurerm_lb_probe.web.id

  ingress_rules = [{
    name                   = "AllowHTTPFromLB"
    priority               = 100
    protocol               = "Tcp"
    destination_port_range = "8080"
    source_address_prefix  = "AzureLoadBalancer"
  }]

  tags = {
    Environment = "production"
    Role        = "web"
  }
}

########################################
# Spot Workers -- ~$56-280/mo (2-10x Standard_D4s_v5 spot)
########################################
# Fully spot-backed worker pool for batch processing,
# background jobs, or CI runners. Can scale to zero when idle.
# Eviction policy set to Delete -- no need to keep disks for
# stateless workers.

module "workers_spot" {
  source = "../"

  name_prefix         = "myapp-prod"
  vmss_name           = "worker"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  subnet_id = module.vnet.private_subnet_ids[0]

  vm_size              = "Standard_D4s_v5"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")
  custom_data          = filebase64("scripts/worker-init.sh")

  os_disk_size_gb = 50
  os_disk_type    = "StandardSSD_LRS"

  priority        = "Spot"
  eviction_policy = "Delete"
  max_bid_price   = -1

  instances          = 2
  enable_autoscaling = true
  min_instances      = 0
  max_instances      = 10

  target_cpu_utilization = 70

  zones = ["1", "2", "3"]

  tags = {
    Environment = "production"
    Role        = "worker"
  }
}
