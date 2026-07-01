resource "kubernetes_cluster_role" "aso_cognitiveservices_projects" {
  metadata {
    name = "azureserviceoperator-cognitiveservices-projects-role"
  }

  rule {
    api_groups = ["cognitiveservices.azure.com"]
    resources  = ["projects"]
    verbs      = ["create", "delete", "get", "list", "patch", "update", "watch"]
  }

  rule {
    api_groups = ["cognitiveservices.azure.com"]
    resources  = ["projects/finalizers", "projects/status"]
    verbs      = ["get", "patch", "update"]
  }

  depends_on = [helm_release.aso]
}

resource "kubernetes_cluster_role_binding" "aso_cognitiveservices_projects" {
  metadata {
    name = "azureserviceoperator-cognitiveservices-projects-rolebinding"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role.aso_cognitiveservices_projects.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = local.aso_service_account_name
    namespace = local.aso_namespace
  }

  depends_on = [kubernetes_cluster_role.aso_cognitiveservices_projects]
}
