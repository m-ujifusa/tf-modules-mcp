########################################
# ACM Certificate Module
########################################
#
# Approximate monthly costs:
#   ACM public certificate:   $0.00 (free)
#   ACM private CA:           $400/mo + $0.75/cert (not covered here)
#
# Note: DNS validation records must be created in Route 53.
# This module creates the cert + optionally creates the validation records.
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "acm-certificate"
  })

  # Build a map of all domain names (primary + SANs) for validation
  all_domains = concat([var.domain_name], var.subject_alternative_names)
}

########################################
# Certificate Request
########################################

resource "aws_acm_certificate" "this" {
  domain_name               = var.domain_name
  subject_alternative_names = var.subject_alternative_names
  validation_method         = var.validation_method

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-cert"
  })
}

########################################
# DNS Validation Records (Route 53)
########################################

resource "aws_route53_record" "validation" {
  for_each = var.route53_zone_id != null ? {
    for dvo in aws_acm_certificate.this.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = var.route53_zone_id
}

resource "aws_acm_certificate_validation" "this" {
  count = var.route53_zone_id != null ? 1 : 0

  certificate_arn         = aws_acm_certificate.this.arn
  validation_record_fqdns = [for record in aws_route53_record.validation : record.fqdn]
}
