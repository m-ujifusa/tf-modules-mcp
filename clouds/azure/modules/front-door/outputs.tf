output "profile_id" {
  description = "Resource ID of the Front Door profile."
  value       = azurerm_cdn_frontdoor_profile.this.id
}

output "profile_name" {
  description = "Name of the Front Door profile."
  value       = azurerm_cdn_frontdoor_profile.this.name
}

output "endpoint_hostnames" {
  description = "Map of endpoint name → default hostname (e.g., 'myapp-prod.z01.azurefd.net')."
  value       = { for k, v in azurerm_cdn_frontdoor_endpoint.this : k => v.host_name }
}

output "custom_domain_validation_tokens" {
  description = "Map of custom domain name → DNS TXT validation token. Create a TXT record '_dnsauth.<host>' with this value to validate domain ownership."
  value       = { for k, v in azurerm_cdn_frontdoor_custom_domain.this : k => v.validation_token }
}

output "waf_policy_id" {
  description = "Resource ID of the WAF policy. Null if WAF is not enabled or SKU is not Premium."
  value       = try(azurerm_cdn_frontdoor_firewall_policy.this[0].id, null)
}
