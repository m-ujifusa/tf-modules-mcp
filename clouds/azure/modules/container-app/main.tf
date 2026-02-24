########################################
# Estimated Monthly Costs (East US)
########################################
#
# Consumption plan pricing:
#   vCPU:   ~$0.000012/vCPU-second
#   Memory: ~$0.0000015/GiB-second
#   Free grant: 180,000 vCPU-seconds + 360,000 GiB-seconds per subscription/mo
#
# Dedicated plan (Workload Profiles):
#   D4 (4 vCPU, 16 GB):  ~$185/mo per node
#   D8 (8 vCPU, 32 GB):  ~$370/mo per node
#   D16 (16 vCPU, 64 GB): ~$740/mo per node
#
# Example monthly costs (Consumption, always-on, beyond free grant):
#   1 container, 0.25 vCPU, 0.5 GB:  ~$8/mo
#   1 container, 0.5 vCPU, 1 GB:     ~$17/mo
#   2 containers, 1 vCPU, 2 GB:      ~$65/mo
#   4 containers, 2 vCPU, 4 GB:      ~$260/mo
#
# Scale-to-zero:
#   If min_replicas = 0, the app scales to zero when idle -- $0 when not running.
#   Great for dev/batch workloads. Not suitable for latency-sensitive production.
#
# Ingress: No additional cost for HTTP ingress or custom domains.
# Managed identity: No additional cost.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "container-app"
  })

  container_app_name = "${var.name_prefix}-${var.container_app_name}"
}

########################################
# Container App
########################################

resource "azurerm_container_app" "this" {
  name                         = local.container_app_name
  resource_group_name          = var.resource_group_name
  container_app_environment_id = var.container_app_environment_id

  revision_mode = var.revision_mode

  # Container definitions
  template {
    dynamic "container" {
      for_each = var.containers

      content {
        name   = container.value.name
        image  = container.value.image
        cpu    = container.value.cpu
        memory = container.value.memory

        dynamic "env" {
          for_each = container.value.env != null ? container.value.env : {}

          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = container.value.secret_env != null ? container.value.secret_env : {}

          content {
            name        = env.key
            secret_name = env.value
          }
        }

        command = container.value.command
        args    = container.value.args
      }
    }

    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    # Scaling rules
    dynamic "http_scale_rule" {
      for_each = [for r in var.scaling_rules : r if r.type == "http"]

      content {
        name                = http_scale_rule.value.name
        concurrent_requests = lookup(http_scale_rule.value.metadata, "concurrentRequests", "10")
      }
    }

    dynamic "custom_scale_rule" {
      for_each = [for r in var.scaling_rules : r if r.type == "custom"]

      content {
        name             = custom_scale_rule.value.name
        custom_rule_type = lookup(custom_scale_rule.value.metadata, "type", "")
        metadata         = { for k, v in custom_scale_rule.value.metadata : k => v if k != "type" }
      }
    }
  }

  # Ingress configuration
  dynamic "ingress" {
    for_each = var.ingress != null ? [var.ingress] : []

    content {
      external_enabled = ingress.value.external_enabled
      target_port      = ingress.value.target_port
      transport        = ingress.value.transport

      traffic_weight {
        percentage      = ingress.value.traffic_weight != null ? ingress.value.traffic_weight.percentage : 100
        latest_revision = ingress.value.traffic_weight != null ? ingress.value.traffic_weight.latest_revision : true
        revision_suffix = ingress.value.traffic_weight != null ? ingress.value.traffic_weight.revision_suffix : null
      }
    }
  }

  # Container registry authentication
  dynamic "registry" {
    for_each = var.registries

    content {
      server               = registry.value.server
      username             = registry.value.username
      password_secret_name = registry.value.password_secret_name
      identity             = registry.value.identity
    }
  }

  # Secrets
  dynamic "secret" {
    for_each = var.secrets

    content {
      name  = secret.value.name
      value = secret.value.value
    }
  }

  # Managed identity
  dynamic "identity" {
    for_each = var.enable_managed_identity ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = var.identity_type == "UserAssigned" ? var.user_assigned_identity_ids : null
    }
  }

  tags = merge(local.common_tags, {
    Name = local.container_app_name
  })
}
