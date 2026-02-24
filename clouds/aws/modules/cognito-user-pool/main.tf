########################################
# Cognito User Pool Module
########################################
#
# Approximate monthly costs:
#   MAU (Monthly Active Users):
#     First 50,000 MAU:            Free (Essentials)
#     50,001 – 100,000 MAU:        $0.0055/MAU
#     100,001 – 1M MAU:            $0.0046/MAU
#   Advanced Security (ENFORCED):  +$0.050/MAU
#   SMS MFA (per message):         ~$0.01/SMS
#
#   Typical cost:
#     10K MAU, no advanced security:  Free
#     100K MAU, advanced security:    ~$4,600/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "cognito-user-pool"
  })
}

########################################
# User Pool
########################################

resource "aws_cognito_user_pool" "this" {
  name                     = "${var.name_prefix}-user-pool"
  username_attributes      = var.username_attributes
  auto_verified_attributes = ["email"]
  mfa_configuration        = var.mfa_configuration

  password_policy {
    minimum_length                   = var.password_minimum_length
    require_uppercase                = var.password_require_uppercase
    require_lowercase                = var.password_require_lowercase
    require_numbers                  = var.password_require_numbers
    require_symbols                  = var.password_require_symbols
  }

  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
  }

  admin_create_user_config {
    allow_admin_create_user_only = var.admin_only_signup
  }

  email_configuration {
    email_sending_account = var.ses_arn != null ? "DEVELOPER" : "COGNITO_DEFAULT"
    source_arn            = var.ses_arn
  }

  software_token_mfa_configuration {
    enabled = var.mfa_configuration != "OFF"
  }

  dynamic "schema" {
    for_each = var.schema_attributes
    content {
      name                     = schema.value.name
      attribute_data_type      = schema.value.attribute_data_type
      required                 = lookup(schema.value, "required", false)
      mutable                  = lookup(schema.value, "mutable", true)
    }
  }

  user_pool_add_ons {
    advanced_security_mode = var.advanced_security_mode
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-user-pool"
  })
}

########################################
# User Pool Domain
########################################

resource "aws_cognito_user_pool_domain" "this" {
  count = var.domain != null ? 1 : 0

  domain          = var.domain
  user_pool_id    = aws_cognito_user_pool.this.id
  certificate_arn = var.acm_certificate_arn
}

########################################
# App Clients
########################################

resource "aws_cognito_user_pool_client" "this" {
  for_each = { for client in var.app_clients : client.name => client }

  name         = each.value.name
  user_pool_id = aws_cognito_user_pool.this.id

  generate_secret                      = lookup(each.value, "generate_secret", false)
  explicit_auth_flows                  = lookup(each.value, "explicit_auth_flows", ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"])
  allowed_oauth_flows                  = lookup(each.value, "allowed_oauth_flows", ["code"])
  allowed_oauth_scopes                 = lookup(each.value, "allowed_oauth_scopes", ["email", "openid", "profile"])
  allowed_oauth_flows_user_pool_client = length(lookup(each.value, "allowed_oauth_flows", ["code"])) > 0
  callback_urls                        = lookup(each.value, "callback_urls", [])
  logout_urls                          = lookup(each.value, "logout_urls", [])
  supported_identity_providers         = lookup(each.value, "supported_identity_providers", ["COGNITO"])

  access_token_validity  = lookup(each.value, "access_token_validity", 1)
  id_token_validity      = lookup(each.value, "id_token_validity", 1)
  refresh_token_validity = lookup(each.value, "refresh_token_validity", 30)

  token_validity_units {
    access_token  = "hours"
    id_token      = "hours"
    refresh_token = "days"
  }
}
