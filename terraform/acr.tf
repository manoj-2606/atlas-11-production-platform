# Azure Container Registry — Basic SKU

resource "azurerm_container_registry" "main" {
  name                = "acratlas11${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false

  tags = local.default_tags
}