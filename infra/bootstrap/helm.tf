resource "kubernetes_namespace" "cert_manager" {
  metadata {
    name = "cert-manager"
  }
}

resource "kubernetes_namespace" "aso" {
  metadata {
    name = local.aso_namespace
  }
}

resource "helm_release" "cert_manager" {
  name       = "cert-manager"
  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  version    = var.cert_manager_chart_version
  namespace  = kubernetes_namespace.cert_manager.metadata[0].name

  values = [yamlencode({
    installCRDs = true
  })]
}

resource "helm_release" "aso" {
  name       = "aso2"
  repository = "https://raw.githubusercontent.com/Azure/azure-service-operator/main/v2/charts"
  chart      = "azure-service-operator"
  version    = var.aso_chart_version
  namespace  = kubernetes_namespace.aso.metadata[0].name

  values = [yamlencode({
    azureSubscriptionID     = var.subscription_id
    azureTenantID           = var.tenant_id
    azureClientID           = azurerm_user_assigned_identity.aso.client_id
    useWorkloadIdentityAuth = true
    crdPattern              = var.aso_crd_patterns
    replicaCount            = var.aso_replica_count
    image = {
      tag = var.aso_image_tag
    }
    serviceAccount = {
      create = true
      name   = local.aso_service_account_name
    }
  })]

  depends_on = [
    azurerm_federated_identity_credential.aso,
    azurerm_role_assignment.aso_contributor,
    helm_release.cert_manager,
  ]
}
