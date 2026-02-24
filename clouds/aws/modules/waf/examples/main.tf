########################################
# WAF v2 -- Example Configurations
########################################
#
# | Configuration                                    | Cost/mo | Use case                              |
# |--------------------------------------------------|---------|---------------------------------------|
# | REGIONAL, 2 managed rules, 10M req, no logging   | ~$19    | ALB protection, standard workloads    |
# | REGIONAL, 5 managed rules, IP blocklist, logging | ~$28    | Production API/app protection         |
# | CLOUDFRONT, 3 managed rules, 100M req            | ~$67    | Global CDN protection                 |
#

########################################
# ALB WAF (Standard Managed Rules)
########################################

module "alb_waf" {
  source = "../"

  name_prefix    = "myapp-prod"
  scope          = "REGIONAL"
  default_action = "allow"

  managed_rule_groups = [
    {
      name     = "AWSManagedRulesCommonRuleSet"
      priority = 10
    },
    {
      name     = "AWSManagedRulesKnownBadInputsRuleSet"
      priority = 20
    }
  ]

  resource_arns = ["arn:aws:elasticloadbalancing:us-east-1:111122223333:loadbalancer/app/myapp-prod/abc123"]

  tags = {
    Environment = "production"
    Service     = "alb-protection"
  }
}

########################################
# Production WAF with IP Blocklist and Logging
########################################

module "prod_waf" {
  source = "../"

  name_prefix    = "myapp-prod-api"
  scope          = "REGIONAL"
  default_action = "allow"

  managed_rule_groups = [
    {
      name     = "AWSManagedRulesCommonRuleSet"
      priority = 10
    },
    {
      name     = "AWSManagedRulesKnownBadInputsRuleSet"
      priority = 20
    },
    {
      name     = "AWSManagedRulesSQLiRuleSet"
      priority = 30
    },
    {
      name     = "AWSManagedRulesAmazonIpReputationList"
      priority = 5
    }
  ]

  ip_sets = [
    {
      name      = "blocked-ips"
      addresses = ["192.0.2.0/24", "198.51.100.0/24"]
    }
  ]

  ip_set_rules = [
    {
      name        = "block-bad-ips"
      priority    = 1
      ip_set_name = "blocked-ips"
      action      = "block"
    }
  ]

  resource_arns       = ["arn:aws:elasticloadbalancing:us-east-1:111122223333:loadbalancer/app/myapp-prod-api/def456"]
  log_destination_arn = "arn:aws:firehose:us-east-1:111122223333:deliverystream/aws-waf-logs-myapp"

  tags = {
    Environment = "production"
    Service     = "api-protection"
  }
}

########################################
# CloudFront WAF (Must Deploy in us-east-1)
########################################

module "cloudfront_waf" {
  source = "../"

  # NOTE: Provider must be configured for us-east-1 when scope=CLOUDFRONT
  name_prefix    = "myapp-prod-cf"
  scope          = "CLOUDFRONT"
  default_action = "allow"

  managed_rule_groups = [
    {
      name     = "AWSManagedRulesCommonRuleSet"
      priority = 10
    },
    {
      name     = "AWSManagedRulesBotControlRuleSet"
      priority = 20
    },
    {
      name     = "AWSManagedRulesAmazonIpReputationList"
      priority = 5
    }
  ]

  # resource_arns not used for CLOUDFRONT scope — association handled in CloudFront distribution

  tags = {
    Environment = "production"
    Service     = "cloudfront-protection"
  }
}
