# Azure Key Vault — Standard, 3 demo secrets

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "main" {
  name                       = "kv-atlas11-${var.environment}"
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = false

  # Pipeline SP — full access for provisioning
  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    secret_permissions = ["Get", "Set", "List", "Delete", "Purge", "Recover"]
  }

  # Workload Identity — read-only for pods
  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = azurerm_user_assigned_identity.workload.principal_id

    secret_permissions = ["Get"]
  }

  tags = local.default_tags
}

# Demo secrets
resource "azurerm_key_vault_secret" "db_connection_string" {
  name         = "db-connection-string"
  value        = "Server=tcp:atlas-db.database.windows.net;Database=atlasdb;Encrypt=true;"
  key_vault_id = azurerm_key_vault.main.id
}

resource "azurerm_key_vault_secret" "api_key" {
  name         = "api-key"
  value        = "atlas-11-api-key-${var.environment}-v1"
  key_vault_id = azurerm_key_vault.main.id
}

resource "azurerm_key_vault_secret" "app_secret" {
  name         = "app-secret"
  value        = "atlas-11-app-secret-${var.environment}-rotatable"
  key_vault_id = azurerm_key_vault.main.id
}