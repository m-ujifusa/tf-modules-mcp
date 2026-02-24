########################################
# Security Group Module
########################################
#
# Approximate monthly costs:
#   Security groups: $0.00 (free)
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "security-group"
  })
}

########################################
# Security Group
########################################

resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-sg"
  description = var.description
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

########################################
# Ingress Rules -- CIDR
########################################

resource "aws_vpc_security_group_ingress_rule" "cidr" {
  for_each = { for rule in var.ingress_rules : "${rule.description}-${rule.from_port}-${rule.to_port}" => rule if lookup(rule, "cidr_ipv4", null) != null || lookup(rule, "cidr_ipv6", null) != null }

  security_group_id = aws_security_group.this.id
  description       = each.value.description
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  ip_protocol       = each.value.protocol
  cidr_ipv4         = lookup(each.value, "cidr_ipv4", null)
  cidr_ipv6         = lookup(each.value, "cidr_ipv6", null)
}

########################################
# Ingress Rules -- Source Security Group
########################################

resource "aws_vpc_security_group_ingress_rule" "source_sg" {
  for_each = { for rule in var.ingress_rules : "${rule.description}-${rule.from_port}-${rule.to_port}" => rule if lookup(rule, "source_security_group_id", null) != null }

  security_group_id            = aws_security_group.this.id
  description                  = each.value.description
  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  ip_protocol                  = each.value.protocol
  referenced_security_group_id = each.value.source_security_group_id
}

########################################
# Egress Rules
########################################

resource "aws_vpc_security_group_egress_rule" "this" {
  for_each = { for idx, rule in var.egress_rules : "${rule.description}-${idx}" => rule }

  security_group_id = aws_security_group.this.id
  description       = each.value.description
  from_port         = lookup(each.value, "from_port", null)
  to_port           = lookup(each.value, "to_port", null)
  ip_protocol       = each.value.protocol
  cidr_ipv4         = lookup(each.value, "cidr_ipv4", null)
  cidr_ipv6         = lookup(each.value, "cidr_ipv6", null)
}
