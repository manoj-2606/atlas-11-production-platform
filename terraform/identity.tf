# Managed Identity + Federated Credential for Workload Identity

resource "azurerm_user_assigned_identity" "workload" {
  name                = "id-atlas-platform-app-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  tags = local.default_tags
}

# Federated Identity Credential — links K8s SA to Azure MI
resource "azurerm_federated_identity_credential" "workload" {
  name                = "fic-atlas-platform-app"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.workload.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = azurerm_kubernetes_cluster.main.oidc_issuer_url
  subject             = "system:serviceaccount:atlas:atlas-platform-app"
}