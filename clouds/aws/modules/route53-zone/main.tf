########################################
# Route 53 Hosted Zone Module
########################################
#
# Approximate monthly costs:
#   Public hosted zone:   $0.50/zone
#   Private hosted zone:  $0.50/zone
#   DNS queries (first 1B/mo): $0.40 per million
#   Health checks:        $0.50–$1.00/check/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "route53-zone"
  })
}

########################################
# Public Hosted Zone
########################################

resource "aws_route53_zone" "public" {
  count = var.create_public_zone ? 1 : 0

  name    = var.domain_name
  comment = coalesce(var.comment, "Managed by Terraform — ${var.domain_name}")

  tags = merge(local.common_tags, {
    Name = var.domain_name
    Type = "public"
  })
}

########################################
# Private Hosted Zone (VNet-linked)
########################################

resource "aws_route53_zone" "private" {
  count = var.create_private_zone ? 1 : 0

  name    = coalesce(var.private_domain_name, var.domain_name)
  comment = "Private zone — managed by Terraform"

  dynamic "vpc" {
    for_each = var.private_vpc_ids
    content {
      vpc_id = vpc.value
    }
  }

  tags = merge(local.common_tags, {
    Name = coalesce(var.private_domain_name, var.domain_name)
    Type = "private"
  })
}

########################################
# Additional VPC associations (private zone)
########################################

resource "aws_route53_zone_association" "extra" {
  for_each = var.create_private_zone ? toset(slice(var.private_vpc_ids, 1, length(var.private_vpc_ids))) : toset([])

  zone_id = aws_route53_zone.private[0].zone_id
  vpc_id  = each.value
}

########################################
# Health Checks
########################################

resource "aws_route53_health_check" "this" {
  for_each = { for hc in var.health_checks : hc.name => hc }

  fqdn              = each.value.fqdn
  port              = each.value.port
  type              = each.value.type
  resource_path     = lookup(each.value, "resource_path", "/")
  failure_threshold = lookup(each.value, "failure_threshold", 3)
  request_interval  = lookup(each.value, "request_interval", 30)

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-${each.key}"
  })
}
