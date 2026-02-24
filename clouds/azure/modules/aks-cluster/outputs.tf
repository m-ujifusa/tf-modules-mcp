########################################
# Cluster
########################################

output "cluster_id" {
  description = "ID of the AKS cluster"
  value       = azurerm_kubernetes_cluster.this.id
}

output "cluster_name" {
  description = "Name of the AKS cluster"
  value       = azurerm_kubernetes_cluster.this.name
}

output "cluster_fqdn" {
  description = "FQDN of the AKS cluster API server"
  value       = azurerm_kubernetes_cluster.this.fqdn
}

output "cluster_private_fqdn" {
  description = "Private FQDN of the AKS cluster API server. Null if not a private cluster."
  value       = azurerm_kubernetes_cluster.this.private_fqdn
}

output "kubernetes_version" {
  description = "Kubernetes version of the cluster"
  value       = azurerm_kubernetes_cluster.this.kubernetes_version
}

########################################
# Kubeconfig
########################################

output "kube_config_raw" {
  description = "Raw kubeconfig for the cluster. Use `az aks get-credentials` for production access."
  value       = azurerm_kubernetes_cluster.this.kube_config_raw
  sensitive   = true
}

output "kube_config_host" {
  description = "Kubernetes API server URL"
  value       = azurerm_kubernetes_cluster.this.kube_config[0].host
  sensitive   = true
}

output "kube_config_client_certificate" {
  description = "Base64-encoded client certificate for the cluster"
  value       = azurerm_kubernetes_cluster.this.kube_config[0].client_certificate
  sensitive   = true
}

output "kube_config_client_key" {
  description = "Base64-encoded client key for the cluster"
  value       = azurerm_kubernetes_cluster.this.kube_config[0].client_key
  sensitive   = true
}

output "kube_config_cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate"
  value       = azurerm_kubernetes_cluster.this.kube_config[0].cluster_ca_certificate
  sensitive   = true
}

########################################
# Identity
########################################

output "cluster_identity_principal_id" {
  description = "Principal ID of the cluster's managed identity"
  value       = azurerm_user_assigned_identity.cluster.principal_id
}

output "cluster_identity_client_id" {
  description = "Client ID of the cluster's managed identity"
  value       = azurerm_user_assigned_identity.cluster.client_id
}

output "kubelet_identity_object_id" {
  description = "Object ID of the kubelet identity (used for pulling images from ACR)"
  value       = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}

output "kubelet_identity_client_id" {
  description = "Client ID of the kubelet identity"
  value       = azurerm_kubernetes_cluster.this.kubelet_identity[0].client_id
}

########################################
# OIDC / Workload Identity
########################################

output "oidc_issuer_url" {
  description = "OIDC issuer URL for workload identity federation. Null if workload identity is disabled."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

########################################
# Networking
########################################

output "node_resource_group" {
  description = "Name of the auto-generated node resource group (MC_*)"
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}

########################################
# Monitoring
########################################

output "log_analytics_workspace_id" {
  description = "ID of the Log Analytics workspace. Null if monitoring is disabled."
  value       = try(azurerm_log_analytics_workspace.cluster[0].id, null)
}

output "log_analytics_workspace_name" {
  description = "Name of the Log Analytics workspace. Null if monitoring is disabled."
  value       = try(azurerm_log_analytics_workspace.cluster[0].name, null)
}
