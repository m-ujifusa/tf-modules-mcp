########################################
# CloudFront Distribution Module
########################################
#
# Approximate monthly costs (us-east-1 origin):
#   Data transfer out (first 10TB): $0.085/GB
#   HTTP requests:   $0.0075/10K
#   HTTPS requests:  $0.0100/10K
#   Shield Standard: free
#   WAF (WebACL):   $5/mo + $1/rule/mo + $0.60/1M req
#
# Typical usage (1TB/mo, 10M req):
#   Data transfer:  ~$85
#   Requests:       ~$10
#   Total:          ~$95/mo
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cloudfront-distribution"
  })
}

########################################
# Origin Access Control (S3 origins)
########################################

resource "aws_cloudfront_origin_access_control" "s3" {
  for_each = { for o in var.origins : o.origin_id => o if lookup(o, "type", "s3") == "s3" }

  name                              = "${var.name_prefix}-${each.key}-oac"
  description                       = "OAC for ${each.key}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

########################################
# Distribution
########################################

resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${var.name_prefix} distribution"
  default_root_object = var.default_root_object
  price_class         = var.price_class
  aliases             = var.aliases
  web_acl_id          = var.web_acl_id
  http_version        = "http2and3"

  dynamic "origin" {
    for_each = { for o in var.origins : o.origin_id => o }
    content {
      domain_name              = origin.value.domain_name
      origin_id                = origin.value.origin_id
      origin_path              = lookup(origin.value, "origin_path", null)
      origin_access_control_id = lookup(origin.value, "type", "s3") == "s3" ? aws_cloudfront_origin_access_control.s3[origin.key].id : null

      dynamic "custom_origin_config" {
        for_each = lookup(origin.value, "type", "s3") != "s3" ? [1] : []
        content {
          http_port              = lookup(origin.value, "http_port", 80)
          https_port             = lookup(origin.value, "https_port", 443)
          origin_protocol_policy = lookup(origin.value, "protocol_policy", "https-only")
          origin_ssl_protocols   = ["TLSv1.2"]
        }
      }

      dynamic "custom_header" {
        for_each = lookup(origin.value, "custom_headers", [])
        content {
          name  = custom_header.value.name
          value = custom_header.value.value
        }
      }
    }
  }

  # Default cache behavior
  default_cache_behavior {
    target_origin_id       = var.default_origin_id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = var.default_allowed_methods
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    cache_policy_id          = var.default_cache_policy_id
    origin_request_policy_id = var.default_origin_request_policy_id

    dynamic "function_association" {
      for_each = var.default_cloudfront_functions
      content {
        event_type   = function_association.value.event_type
        function_arn = function_association.value.function_arn
      }
    }
  }

  # Additional cache behaviors (path patterns)
  dynamic "ordered_cache_behavior" {
    for_each = var.cache_behaviors
    content {
      path_pattern           = ordered_cache_behavior.value.path_pattern
      target_origin_id       = ordered_cache_behavior.value.origin_id
      viewer_protocol_policy = "redirect-to-https"
      allowed_methods        = lookup(ordered_cache_behavior.value, "allowed_methods", ["GET", "HEAD", "OPTIONS"])
      cached_methods         = ["GET", "HEAD"]
      compress               = true

      cache_policy_id          = lookup(ordered_cache_behavior.value, "cache_policy_id", var.default_cache_policy_id)
      origin_request_policy_id = lookup(ordered_cache_behavior.value, "origin_request_policy_id", var.default_origin_request_policy_id)
    }
  }

  # Custom error responses (SPA routing)
  dynamic "custom_error_response" {
    for_each = var.custom_error_responses
    content {
      error_code            = custom_error_response.value.error_code
      response_code         = lookup(custom_error_response.value, "response_code", 200)
      response_page_path    = lookup(custom_error_response.value, "response_page_path", "/index.html")
      error_caching_min_ttl = lookup(custom_error_response.value, "error_caching_min_ttl", 10)
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = var.geo_restriction_type
      locations        = var.geo_restriction_locations
    }
  }

  viewer_certificate {
    acm_certificate_arn            = var.certificate_arn
    cloudfront_default_certificate = var.certificate_arn == null
    ssl_support_method             = var.certificate_arn != null ? "sni-only" : null
    minimum_protocol_version       = var.certificate_arn != null ? "TLSv1.2_2021" : "TLSv1"
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-cf"
  })
}
