# Premium (HSM-backed) Key Vault, RBAC authorization model, purge
# protection, no public network access. PCI Req 3 / HIPAA §164.312(a)(2)(iv).

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "this" {
  name                        = "kv-${var.environment}-${substr(md5(var.resource_group_name), 0, 6)}"
  location                     = var.location
  resource_group_name          = var.resource_group_name
  tenant_id                    = data.azurerm_client_config.current.tenant_id
  sku_name                     = "premium"

  enable_rbac_authorization    = true
  purge_protection_enabled     = true
  soft_delete_retention_days   = 90

  public_network_access_enabled = false

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
  }

  tags = var.tags
}

resource "azurerm_key_vault_key" "cmk" {
  name         = "cmk-storage-${var.environment}"
  key_vault_id = azurerm_key_vault.this.id
  key_type     = "RSA-HSM"
  key_size     = 2048

  key_opts = ["decrypt", "encrypt", "wrapKey", "unwrapKey"]
}

resource "azurerm_private_endpoint" "kv" {
  name                = "pe-kv-${var.environment}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  subnet_id            = var.private_endpoint_subnet_id
  tags                 = var.tags

  private_service_connection {
    name                           = "psc-kv"
    private_connection_resource_id = azurerm_key_vault.this.id
    subresource_names               = ["vault"]
    is_manual_connection             = false
  }
}

resource "azurerm_monitor_diagnostic_setting" "kv" {
  name                       = "diag-kv-${var.environment}"
  target_resource_id         = azurerm_key_vault.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AuditEvent"
  }

  metric {
    category = "AllMetrics"
  }
}
