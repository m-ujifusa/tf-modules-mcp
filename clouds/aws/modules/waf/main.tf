########################################
# WAF v2 Module
########################################
#
# Approximate monthly costs:
#   Web ACL:                      $5.00/month
#   Rule group (per group):       $1.00/month
#   Managed rule group (per):     $1.00/month
#   Requests processed:           $0.60 per 1M requests
#   Log delivery (to S3/CW):      $0.75 per 1M requests logged
#
#   Typical cost:
#     Dev (2 managed rules, 1M req/mo):   ~$8/month
#     Prod (5 managed rules, 100M req/mo): ~$70/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "waf"
  })

  waf_name = "${var.name_prefix}-waf"
}

########################################
# IP Sets
########################################

resource "aws_wafv2_ip_set" "this" {
  for_each = { for ip_set in var.ip_sets : ip_set.name => ip_set }

  name               = "${var.name_prefix}-${each.key}"
  scope              = var.scope
  ip_address_version = each.value.ip_address_version
  addresses          = each.value.addresses

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.key}"
  })
}

########################################
# Web ACL
########################################

resource "aws_wafv2_web_acl" "this" {
  name  = local.waf_name
  scope = var.scope

  default_action {
    dynamic "allow" {
      for_each = var.default_action == "allow" ? [1] : []
      content {}
    }

    dynamic "block" {
      for_each = var.default_action == "block" ? [1] : []
      content {}
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = local.waf_name
    sampled_requests_enabled   = true
  }

  # Managed rule groups
  dynamic "rule" {
    for_each = { for mgr in var.managed_rule_groups : mgr.name => mgr }
    content {
      name     = rule.key
      priority = rule.value.priority

      override_action {
        dynamic "none" {
          for_each = lookup(rule.value, "override_action", "none") == "none" ? [1] : []
          content {}
        }
        dynamic "count" {
          for_each = lookup(rule.value, "override_action", "none") == "count" ? [1] : []
          content {}
        }
      }

      statement {
        managed_rule_group_statement {
          name        = rule.value.name
          vendor_name = lookup(rule.value, "vendor_name", "AWS")
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${local.waf_name}-${rule.key}"
        sampled_requests_enabled   = true
      }
    }
  }

  # IP set rules
  dynamic "rule" {
    for_each = { for ip_rule in var.ip_set_rules : ip_rule.name => ip_rule }
    content {
      name     = rule.key
      priority = rule.value.priority

      action {
        dynamic "block" {
          for_each = lookup(rule.value, "action", "block") == "block" ? [1] : []
          content {}
        }
        dynamic "allow" {
          for_each = lookup(rule.value, "action", "block") == "allow" ? [1] : []
          content {}
        }
        dynamic "count" {
          for_each = lookup(rule.value, "action", "block") == "count" ? [1] : []
          content {}
        }
      }

      statement {
        ip_set_reference_statement {
          arn = aws_wafv2_ip_set.this[rule.value.ip_set_name].arn
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${local.waf_name}-${rule.key}"
        sampled_requests_enabled   = true
      }
    }
  }

  tags = merge(local.common_tags, {
    Name = local.waf_name
  })
}

########################################
# WAF Association (REGIONAL scope only)
########################################

resource "aws_wafv2_web_acl_association" "this" {
  for_each = var.scope == "REGIONAL" ? toset(var.resource_arns) : toset([])

  resource_arn = each.value
  web_acl_arn  = aws_wafv2_web_acl.this.arn
}

########################################
# WAF Logging Configuration
########################################

resource "aws_wafv2_web_acl_logging_configuration" "this" {
  count = var.log_destination_arn != null ? 1 : 0

  resource_arn            = aws_wafv2_web_acl.this.arn
  log_destination_configs = [var.log_destination_arn]
}
