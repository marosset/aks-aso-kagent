output "resource_group_name" {
  description = "Bootstrap resource group name."
  value       = azurerm_resource_group.this.name
}

output "subscription_id" {
  description = "Azure subscription ID."
  value       = var.subscription_id
}

output "tenant_id" {
  description = "Microsoft Entra tenant ID."
  value       = var.tenant_id
}

output "location" {
  description = "Azure region."
  value       = azurerm_resource_group.this.location
}

output "aks_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.this.name
}

output "aks_oidc_issuer_url" {
  description = "AKS OIDC issuer URL."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "aso_identity_client_id" {
  description = "ASO managed identity client ID."
  value       = azurerm_user_assigned_identity.aso.client_id
}

output "aso_namespace" {
  description = "ASO namespace."
  value       = local.aso_namespace
}
