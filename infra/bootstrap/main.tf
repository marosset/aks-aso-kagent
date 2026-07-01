resource "random_string" "suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = true
  special = false
}

locals {
  normalized_prefix        = lower(replace(var.name_prefix, "_", "-"))
  suffix                   = random_string.suffix.result
  resource_group_name      = "rg-${local.normalized_prefix}-${local.suffix}"
  aks_name                 = "aks-${local.normalized_prefix}-${local.suffix}"
  aso_identity_name        = "uami-aso-${local.suffix}"
  aso_namespace            = "azureserviceoperator-system"
  aso_service_account_name = "azureserviceoperator-default"
}

resource "azurerm_resource_group" "this" {
  name     = local.resource_group_name
  location = var.location
  tags     = var.tags
}
