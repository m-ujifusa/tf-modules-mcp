########################################
# Estimated Monthly Costs (Standard/Premium tier)
########################################
#
# Azure Front Door (Standard tier):
#   Profile:          $35/mo flat
#   Routing rules:    $5/rule/mo (first 5 included)
#   Data transfer (outbound from edge, Zone 1 - NA/EU):
#     First 10 TB:    $0.087/GB
#     Next 40 TB:     $0.083/GB
#   Origin requests:  $0.008/10k requests
#
# Azure Front Door (Premium tier - includes WAF, Private Link):
#   Profile:          $330/mo flat
#   WAF policies:     included
#   Private Link origins: $0.02/hr per origin (~$14.40/mo)
#
# Examples:
#   Standard, low traffic (1 TB/mo):        ~$122/mo
#   Standard, medium (10 TB/mo):            ~$905/mo
#   Premium, with WAF and Private Link:     ~$345/mo base + traffic
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "front-door"
  })
}

########################################
# Front Door Profile
########################################

resource "azurerm_cdn_frontdoor_profile" "this" {
  name                = "${var.name_prefix}-afd"
  resource_group_name = var.resource_group_name
  sku_name            = var.sku_name

  response_timeout_seconds = var.response_timeout_seconds

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-afd"
  })
}

########################################
# Endpoints
########################################

resource "azurerm_cdn_frontdoor_endpoint" "this" {
  for_each = { for e in var.endpoints : e.name => e }

  name                     = each.value.name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this.id
  enabled                  = each.value.enabled

  tags = local.common_tags
}

########################################
# Origin Groups
########################################

resource "azurerm_cdn_frontdoor_origin_group" "this" {
  for_each = { for g in var.origin_groups : g.name => g }

  name                     = each.value.name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this.id

  session_affinity_enabled = each.value.session_affinity_enabled

  load_balancing {
    sample_size                        = each.value.lb_sample_size
    successful_samples_required        = each.value.lb_successful_samples_required
    additional_latency_in_milliseconds = each.value.lb_additional_latency_ms
  }

  dynamic "health_probe" {
    for_each = each.value.health_probe_path != null ? [1] : []

    content {
      path                = each.value.health_probe_path
      request_type        = "HEAD"
      protocol            = each.value.health_probe_protocol
      interval_in_seconds = each.value.health_probe_interval_seconds
    }
  }
}

########################################
# Origins
########################################

resource "azurerm_cdn_frontdoor_origin" "this" {
  for_each = { for o in var.origins : o.name => o }

  name                          = each.value.name
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.this[each.value.origin_group_name].id
  enabled                       = each.value.enabled

  host_name          = each.value.host_name
  origin_host_header = each.value.origin_host_header != null ? each.value.origin_host_header : each.value.host_name
  http_port          = each.value.http_port
  https_port         = each.value.https_port
  priority           = each.value.priority
  weight             = each.value.weight

  certificate_name_check_enabled = each.value.certificate_name_check_enabled
}

########################################
# Custom Domains
########################################

resource "azurerm_cdn_frontdoor_custom_domain" "this" {
  for_each = { for d in var.custom_domains : d.name => d }

  name                     = each.value.name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this.id
  host_name                = each.value.host_name

  tls {
    certificate_type    = "ManagedCertificate"
    minimum_tls_version = "TLS12"
  }
}

########################################
# Routes
########################################

resource "azurerm_cdn_frontdoor_route" "this" {
  for_each = { for r in var.routes : r.name => r }

  name                          = each.value.name
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.this[each.value.endpoint_name].id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.this[each.value.origin_group_name].id
  cdn_frontdoor_origin_ids      = [for o in var.origins : azurerm_cdn_frontdoor_origin.this[o.name].id if o.origin_group_name == each.value.origin_group_name]

  patterns_to_match  = each.value.patterns_to_match
  supported_protocols = each.value.supported_protocols
  https_redirect_enabled = each.value.https_redirect_enabled
  forwarding_protocol    = each.value.forwarding_protocol
  link_to_default_domain = each.value.link_to_default_domain

  cdn_frontdoor_custom_domain_ids = [
    for d in var.custom_domains :
    azurerm_cdn_frontdoor_custom_domain.this[d.name].id
    if contains(each.value.custom_domain_names, d.name)
  ]
}

########################################
# WAF Policy (Premium only)
########################################

resource "azurerm_cdn_frontdoor_firewall_policy" "this" {
  count = var.sku_name == "Premium_AzureFrontDoor" && var.enable_waf ? 1 : 0

  name                = "${replace(var.name_prefix, "-", "")}waf"
  resource_group_name = var.resource_group_name
  sku_name            = var.sku_name
  enabled             = true
  mode                = var.waf_mode

  managed_rule {
    type    = "DefaultRuleSet"
    version = "1.0"
    action  = "Block"
  }

  managed_rule {
    type    = "Microsoft_BotManagerRuleSet"
    version = "1.0"
    action  = "Block"
  }

  tags = local.common_tags
}

resource "azurerm_cdn_frontdoor_security_policy" "this" {
  count = var.sku_name == "Premium_AzureFrontDoor" && var.enable_waf ? 1 : 0

  name                     = "${var.name_prefix}-waf-policy"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this.id

  security_policies {
    firewall {
      cdn_frontdoor_firewall_policy_id = azurerm_cdn_frontdoor_firewall_policy.this[0].id

      association {
        patterns_to_match = ["/*"]

        dynamic "domain" {
          for_each = azurerm_cdn_frontdoor_endpoint.this

          content {
            cdn_frontdoor_domain_id = domain.value.id
          }
        }
      }
    }
  }
}

########################################
# Diagnostic Settings
########################################

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "${var.name_prefix}-afd-diag"
  target_resource_id         = azurerm_cdn_frontdoor_profile.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "FrontDoorAccessLog"
  }

  enabled_log {
    category = "FrontDoorHealthProbeLog"
  }

  enabled_log {
    category = "FrontDoorWebApplicationFirewallLog"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
