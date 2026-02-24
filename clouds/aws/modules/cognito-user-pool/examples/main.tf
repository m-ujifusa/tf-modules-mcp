########################################
# Cognito User Pool -- Example Configurations
########################################
#
# | Configuration                                    | Cost/mo (50K MAU) | Use case                         |
# |--------------------------------------------------|-------------------|----------------------------------|
# | Self-signup, OPTIONAL MFA, no advanced security  | Free              | Public consumer apps             |
# | Admin-only signup, ON MFA, ENFORCED security     | ~$2,500           | Internal tools / high security   |
# | Self-signup, OPTIONAL MFA, custom domain + SES   | Free + SES costs  | Branded auth with custom domain  |
#

########################################
# Consumer App User Pool (Self-Signup)
########################################

module "consumer_user_pool" {
  source = "../"

  name_prefix          = "myapp-prod"
  username_attributes  = ["email"]
  admin_only_signup    = false
  mfa_configuration    = "OPTIONAL"
  advanced_security_mode = "AUDIT"

  password_minimum_length    = 12
  password_require_uppercase = true
  password_require_lowercase = true
  password_require_numbers   = true
  password_require_symbols   = true

  app_clients = [
    {
      name                 = "web-app"
      generate_secret      = false
      callback_urls        = ["https://app.example.com/callback"]
      logout_urls          = ["https://app.example.com/logout"]
      allowed_oauth_flows  = ["code"]
      allowed_oauth_scopes = ["email", "openid", "profile"]
      access_token_validity  = 1
      id_token_validity      = 1
      refresh_token_validity = 30
    }
  ]

  tags = {
    Environment = "production"
    Service     = "auth"
  }
}

########################################
# Internal Tool Pool (Admin-Only Signup, Strict MFA)
########################################

module "internal_user_pool" {
  source = "../"

  name_prefix            = "myapp-internal"
  username_attributes    = ["email"]
  admin_only_signup      = true
  mfa_configuration      = "ON"
  advanced_security_mode = "ENFORCED"

  app_clients = [
    {
      name                 = "internal-web"
      generate_secret      = false
      callback_urls        = ["https://internal.example.com/callback"]
      logout_urls          = ["https://internal.example.com/logout"]
      allowed_oauth_flows  = ["code"]
      allowed_oauth_scopes = ["email", "openid", "profile"]
    },
    {
      name            = "backend-service"
      generate_secret = true
      allowed_oauth_flows  = ["client_credentials"]
      allowed_oauth_scopes = ["myapp/read", "myapp/write"]
    }
  ]

  schema_attributes = [
    {
      name                = "department"
      attribute_data_type = "String"
      required            = false
      mutable             = true
    }
  ]

  tags = {
    Environment = "production"
    Service     = "internal-auth"
  }
}

########################################
# Branded Pool (Custom Domain + SES)
########################################

module "branded_user_pool" {
  source = "../"

  name_prefix          = "myapp-branded"
  username_attributes  = ["email"]
  mfa_configuration    = "OPTIONAL"
  advanced_security_mode = "ENFORCED"

  ses_arn             = "arn:aws:ses:us-east-1:111122223333:identity/noreply@example.com"
  domain              = "auth.example.com"
  acm_certificate_arn = "arn:aws:acm:us-east-1:111122223333:certificate/example-cert-id"

  app_clients = [
    {
      name                 = "spa"
      generate_secret      = false
      callback_urls        = ["https://app.example.com/callback", "http://localhost:3000/callback"]
      logout_urls          = ["https://app.example.com/logout"]
      allowed_oauth_flows  = ["code"]
      allowed_oauth_scopes = ["email", "openid", "profile"]
    }
  ]

  tags = {
    Environment = "production"
    Service     = "branded-auth"
  }
}
