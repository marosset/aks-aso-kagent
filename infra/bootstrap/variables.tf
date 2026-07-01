variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID."
  type        = string
}

variable "location" {
  description = "Azure region for the AKS and Foundry demo resources."
  type        = string
  default     = "uksouth"
}

variable "name_prefix" {
  description = "Prefix used for generated Azure resource names."
  type        = string
  default     = "aks-aso-kagent"
}

variable "tags" {
  description = "Tags applied to Azure resources created by OpenTofu."
  type        = map(string)
  default = {
    project = "aks-aso-kagent"
  }
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version. Leave null for the AKS default."
  type        = string
  default     = null
}

variable "node_count" {
  description = "Number of nodes in the default AKS node pool."
  type        = number
  default     = 2
}

variable "node_vm_size" {
  description = "VM size for the default AKS node pool."
  type        = string
  default     = "Standard_D4s_v5"
}

variable "aso_chart_version" {
  description = "Azure Service Operator Helm chart version. The v2.20.0 source tag currently reports chart version 2.19.0."
  type        = string
  default     = "2.19.0"
}

variable "aso_image_tag" {
  description = "Azure Service Operator image tag."
  type        = string
  default     = "v2.20.0"
}

variable "aso_replica_count" {
  description = "ASO controller replica count."
  type        = number
  default     = 1
}

variable "cert_manager_chart_version" {
  description = "cert-manager Helm chart version."
  type        = string
  default     = "v1.14.5"
}

variable "aso_crd_patterns" {
  description = "ASO CRD groups to install."
  type        = list(string)
  default = [
    "resources.azure.com/*",
    "managedidentity.azure.com/*",
    "authorization.azure.com/*",
    "cognitiveservices.azure.com/*",
  ]
}
