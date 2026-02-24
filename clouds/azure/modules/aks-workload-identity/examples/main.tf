########################################
# AKS Workload Identity Module -- Example Configurations
########################################
#
# Estimated Monthly Costs (all regions):
#
# | Configuration                     | Identity | Federation | RBAC Roles | Total   |
# |-----------------------------------|----------|------------|------------|---------|
# | External DNS (1 role)             | $0       | $0         | $0         | $0/mo   |
# | Cert-Manager (1 role)             | $0       | $0         | $0         | $0/mo   |
# | App workload (multiple roles)     | $0       | $0         | $0         | $0/mo   |
#
# All configurations are free. Managed identities, federated
# credentials, and role assignments have no Azure cost.
#

########################################
# External DNS -- $0/mo
########################################
# Grants the external-dns controller permission to manage DNS
# records in an Azure DNS zone. The controller runs in K8s and
# automatically creates/updates DNS records for Ingress resources.
#
# Kubernetes setup (Helm or manifest):
#   serviceAccount:
#     annotations:
#       azure.workload.identity/client-id: <identity_client_id output>
#   podLabels:
#     azure.workload.identity/use: "true"

module "workload_identity_external_dns" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  identity_name        = "external-dns"
  oidc_issuer_url      = module.aks.oidc_issuer_url
  namespace            = "external-dns"
  service_account_name = "external-dns"

  role_assignments = {
    dns = {
      scope                = azurerm_dns_zone.example.id
      role_definition_name = "DNS Zone Contributor"
    }
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Cert-Manager -- $0/mo
########################################
# Grants cert-manager permission to create DNS-01 challenge
# records for Let's Encrypt certificate validation. Scoped
# to the DNS zone where challenge records are written.
#
# Kubernetes setup (ClusterIssuer):
#   spec:
#     acme:
#       solvers:
#         - dns01:
#             azureDNS:
#               managedIdentity:
#                 clientID: <identity_client_id output>

module "workload_identity_cert_manager" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  identity_name        = "cert-manager"
  oidc_issuer_url      = module.aks.oidc_issuer_url
  namespace            = "cert-manager"
  service_account_name = "cert-manager"

  role_assignments = {
    dns = {
      scope                = azurerm_dns_zone.example.id
      role_definition_name = "DNS Zone Contributor"
    }
  }

  tags = {
    Environment = "production"
  }
}

########################################
# Application Workload -- $0/mo
########################################
# Grants an application pod access to multiple Azure resources:
# - Storage Blob Data Contributor on a storage account (read/write blobs)
# - Key Vault Secrets User on a Key Vault (read secrets)
#
# This pattern replaces mounting storage keys or Key Vault
# credentials as Kubernetes secrets. The pod authenticates
# to Azure natively via workload identity -- no secrets to rotate.
#
# Kubernetes setup (deployment):
#   spec:
#     serviceAccountName: app-backend
#     containers:
#       - env:
#           - name: AZURE_CLIENT_ID
#             value: <identity_client_id output>
#     metadata:
#       labels:
#         azure.workload.identity/use: "true"

module "workload_identity_app" {
  source = "../"

  name_prefix         = "myapp-prod"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  identity_name        = "app-backend"
  oidc_issuer_url      = module.aks.oidc_issuer_url
  namespace            = "default"
  service_account_name = "app-backend"

  role_assignments = {
    storage = {
      scope                = azurerm_storage_account.app.id
      role_definition_name = "Storage Blob Data Contributor"
    }
    keyvault = {
      scope                = azurerm_key_vault.app.id
      role_definition_name = "Key Vault Secrets User"
    }
  }

  tags = {
    Environment = "production"
  }
}
