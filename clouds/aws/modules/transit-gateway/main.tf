########################################
# Transit Gateway Module
########################################
#
# Approximate monthly costs (us-east-1):
#   TGW attachment (per VPC/VPN):  $0.05/hr  (~$36/mo each)
#   Data processed:                $0.02/GB
#   Peering attachment:            $0.05/hr  (~$36/mo)
#
# Typical setup (3 VPC attachments):
#   Attachments: ~$108/mo
#   Data (100GB): ~$2
#   Total: ~$110/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "transit-gateway"
  })
}

########################################
# Transit Gateway
########################################

resource "aws_ec2_transit_gateway" "this" {
  description                     = coalesce(var.description, "${var.name_prefix} Transit Gateway")
  amazon_side_asn                 = var.amazon_side_asn
  auto_accept_shared_attachments  = var.auto_accept_shared_attachments ? "enable" : "disable"
  default_route_table_association = var.default_route_table_association ? "enable" : "disable"
  default_route_table_propagation = var.default_route_table_propagation ? "enable" : "disable"
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"
  multicast_support               = var.enable_multicast ? "enable" : "disable"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-tgw"
  })
}

########################################
# VPC Attachments
########################################

resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  for_each = { for a in var.vpc_attachments : a.name => a }

  transit_gateway_id = aws_ec2_transit_gateway.this.id
  vpc_id             = each.value.vpc_id
  subnet_ids         = each.value.subnet_ids

  dns_support                                     = "enable"
  transit_gateway_default_route_table_association = lookup(each.value, "associate_default_route_table", true)
  transit_gateway_default_route_table_propagation = lookup(each.value, "propagate_default_route_table", true)
  appliance_mode_support                          = lookup(each.value, "appliance_mode", false) ? "enable" : "disable"

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-tgw-attach-${each.key}"
  })
}

########################################
# Route Tables
########################################

resource "aws_ec2_transit_gateway_route_table" "this" {
  for_each = toset(var.route_table_names)

  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-tgw-rt-${each.value}"
  })
}

########################################
# Route Table Associations
########################################

resource "aws_ec2_transit_gateway_route_table_association" "this" {
  for_each = { for a in var.route_table_associations : "${a.attachment}-${a.route_table}" => a }

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.value.attachment].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
}

########################################
# Route Table Propagations
########################################

resource "aws_ec2_transit_gateway_route_table_propagation" "this" {
  for_each = { for p in var.route_table_propagations : "${p.attachment}-${p.route_table}" => p }

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.value.attachment].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
}

########################################
# Static Routes
########################################

resource "aws_ec2_transit_gateway_route" "this" {
  for_each = { for r in var.static_routes : "${r.route_table}-${r.destination_cidr}" => r }

  destination_cidr_block         = each.value.destination_cidr
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
  transit_gateway_attachment_id  = lookup(each.value, "attachment", null) != null ? aws_ec2_transit_gateway_vpc_attachment.this[each.value.attachment].id : null
  blackhole                      = lookup(each.value, "blackhole", false)
}

########################################
# RAM Share (cross-account)
########################################

resource "aws_ram_resource_share" "this" {
  count = var.share_with_principals != null ? 1 : 0

  name                      = "${var.name_prefix}-tgw-share"
  allow_external_principals = var.allow_external_principals

  tags = local.common_tags
}

resource "aws_ram_resource_association" "tgw" {
  count = var.share_with_principals != null ? 1 : 0

  resource_arn       = aws_ec2_transit_gateway.this.arn
  resource_share_arn = aws_ram_resource_share.this[0].arn
}

resource "aws_ram_principal_association" "this" {
  for_each = var.share_with_principals != null ? toset(var.share_with_principals) : toset([])

  principal          = each.value
  resource_share_arn = aws_ram_resource_share.this[0].arn
}
