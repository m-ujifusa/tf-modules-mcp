########################################
# Estimated Monthly Costs (East US)
########################################
#
# Costs are dominated by VM instances. Total = (instance cost) x (instance count).
#
# Example monthly costs for a 2-instance VMSS:
#
# | VM Size           | vCPU | Mem  | Priority | Per Instance | 2 Instances | Use Case                     |
# |-------------------|------|------|----------|-------------|-------------|------------------------------|
# | Standard_B2s      | 2    | 4 GB | Regular  | ~$30        | ~$60        | Bastion, tiny services       |
# | Standard_B2s      | 2    | 4 GB | Spot     | ~$9         | ~$18        | Dev, fault-tolerant          |
# | Standard_D2s_v5   | 2    | 8 GB | Regular  | ~$70        | ~$140       | Small web apps, staging      |
# | Standard_D2s_v5   | 2    | 8 GB | Spot     | ~$14        | ~$28        | Dev, fault-tolerant          |
# | Standard_D4s_v5   | 4    | 16GB | Regular  | ~$140       | ~$280       | Medium production workloads  |
# | Standard_D4s_v5   | 4    | 16GB | Spot     | ~$28        | ~$56        | Cost-optimized production    |
# | Standard_D8s_v5   | 8    | 32GB | Regular  | ~$281       | ~$562       | Large production workloads   |
#
# OS Disk:
#   Standard_LRS:    ~$0.04/GB/mo  (30 GB = ~$1.20/instance)
#   StandardSSD_LRS: ~$0.075/GB/mo (30 GB = ~$2.25/instance)
#   Premium_LRS:     ~$0.135/GB/mo (30 GB = ~$4.05/instance)
#
# Data transfer: $0.087/GB outbound (first 100 GB/mo free within some regions).
#
# VMSS, autoscale settings, NSGs: Free
#

locals {
  full_name = "${var.name_prefix}-${var.vmss_name}"

  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "vm-scale-set"
  })
}

########################################
# Network Security Group
########################################

resource "azurerm_network_security_group" "instance" {
  name                = "${local.full_name}-vmss-nsg"
  resource_group_name = var.resource_group_name
  location            = var.location

  # Allow all outbound by default (Azure default, explicit for clarity)
  security_rule {
    name                       = "AllowAllOutbound"
    priority                   = 4000
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  dynamic "security_rule" {
    for_each = var.ingress_rules

    content {
      name                       = security_rule.value.name
      priority                   = security_rule.value.priority
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = security_rule.value.protocol
      source_port_range          = "*"
      destination_port_range     = security_rule.value.destination_port_range
      destination_port_ranges    = security_rule.value.destination_port_ranges
      source_address_prefix      = security_rule.value.source_address_prefix
      destination_address_prefix = security_rule.value.destination_address_prefix
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.full_name}-vmss-nsg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# Virtual Machine Scale Set
########################################

resource "azurerm_linux_virtual_machine_scale_set" "this" {
  name                = local.full_name
  resource_group_name = var.resource_group_name
  location            = var.location

  sku       = var.vm_size
  instances = var.instances

  admin_username                  = var.admin_username
  disable_password_authentication = true

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.admin_ssh_public_key
  }

  source_image_reference {
    publisher = var.source_image_reference.publisher
    offer     = var.source_image_reference.offer
    sku       = var.source_image_reference.sku
    version   = var.source_image_reference.version
  }

  os_disk {
    storage_account_type = var.os_disk_type
    caching              = "ReadWrite"
    disk_size_gb         = var.os_disk_size_gb
  }

  network_interface {
    name    = "${local.full_name}-nic"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = var.subnet_id
    }

    network_security_group_id = azurerm_network_security_group.instance.id
  }

  custom_data = var.custom_data

  # Spot VM configuration
  priority        = var.priority
  eviction_policy = var.priority == "Spot" ? var.eviction_policy : null
  max_bid_price   = var.priority == "Spot" ? var.max_bid_price : null

  # Availability zones
  zones        = length(var.zones) > 0 ? var.zones : null
  zone_balance = length(var.zones) > 1

  # Upgrade policy
  upgrade_mode = var.upgrade_mode

  dynamic "rolling_upgrade_policy" {
    for_each = var.upgrade_mode == "Rolling" ? [1] : []

    content {
      max_batch_instance_percent              = 20
      max_unhealthy_instance_percent          = 20
      max_unhealthy_upgraded_instance_percent = 5
      pause_time_between_batches              = "PT0S"
    }
  }

  # Health probe for load balancer integration
  health_probe_id = var.health_probe_id

  # Encryption at host
  encryption_at_host_enabled = var.os_disk_encryption_enabled

  # Managed identity
  dynamic "identity" {
    for_each = var.enable_managed_identity ? [1] : []

    content {
      type = "SystemAssigned"
    }
  }

  tags = merge(local.common_tags, {
    Name = local.full_name
  })

  lifecycle {
    ignore_changes = [instances] # Managed by autoscaler
  }
}

########################################
# Autoscale Setting
########################################
#
# Azure Monitor autoscale uses metric-based rules (not target tracking
# like AWS). We create two rules to approximate target tracking:
#   - Scale OUT when avg CPU > target for 10 min (increase by 1)
#   - Scale IN when avg CPU < (target - 10) for 10 min (decrease by 1)
#

resource "azurerm_monitor_autoscale_setting" "this" {
  count = var.enable_autoscaling ? 1 : 0

  name                = "${local.full_name}-autoscale"
  resource_group_name = var.resource_group_name
  location            = var.location

  target_resource_id = azurerm_linux_virtual_machine_scale_set.this.id

  profile {
    name = "default"

    capacity {
      default = var.instances
      minimum = var.min_instances
      maximum = var.max_instances
    }

    # Scale OUT: CPU > target threshold for 10 minutes
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = var.target_cpu_utilization
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }

    # Scale IN: CPU < (target - 10) for 10 minutes
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = max(var.target_cpu_utilization - 10, 5)
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }
  }

  tags = local.common_tags
}
