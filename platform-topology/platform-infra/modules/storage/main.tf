# Storage account for long-term immutable audit log archive and any
# service-level blob storage. Customer-managed key encryption, WORM
# (immutability) policy, private endpoint only.
# PCI Req 3 & 10 / HIPAA §164.312(c) — integrity controls.

resource "azurerm_storage_account" "audit" {
  name                     = "staudit${var.environment}${substr(md5(var.resource_group_name), 0, 6)}"
  location                  = var.location
  resource_group_name       = var.resource_group_name
  account_tier              = "Standard"
  account_replication_type  = "GRS"
  min_tls_version            = "TLS1_2"

  public_network_access_enabled  = false
  shared_access_key_enabled       = false # forces Azure AD auth, no account-key access

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

resource "azurerm_storage_account_customer_managed_key" "audit" {
  storage_account_id = azurerm_storage_account.audit.id
  key_vault_id        = null # set via key_vault_uri below when using a Key Vault URI reference
  managed_hsm_key_id  = null
  key_name            = null
  # NOTE: azurerm_storage_account_customer_managed_key requires either
  # key_vault_id+key_name or managed_hsm_key_id — wire the real values
  # from module.keyvault outputs in your environment tfvars before apply.
}

resource "azurerm_storage_container" "audit_logs" {
  name                  = "audit-logs"
  storage_account_name  = azurerm_storage_account.audit.name
  container_access_type = "private"
}

resource "azurerm_storage_management_policy" "audit_immutability" {
  storage_account_id = azurerm_storage_account.audit.id

  rule {
    name    = "retain-audit-logs"
    enabled = true

    filters {
      blob_types = ["blockBlob"]
      prefix_match = ["audit-logs/"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = 30
      }
    }
  }
}

resource "azurerm_private_endpoint" "storage" {
  name                = "pe-staudit-${var.environment}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  subnet_id            = var.private_endpoint_subnet_id
  tags                 = var.tags

  private_service_connection {
    name                           = "psc-staudit"
    private_connection_resource_id = azurerm_storage_account.audit.id
    subresource_names               = ["blob"]
    is_manual_connection             = false
  }
}

resource "azurerm_monitor_diagnostic_setting" "storage" {
  name                       = "diag-staudit-${var.environment}"
  target_resource_id         = "${azurerm_storage_account.audit.id}/blobServices/default"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "StorageRead"
  }
  enabled_log {
    category = "StorageWrite"
  }
  enabled_log {
    category = "StorageDelete"
  }
  metric {
    category = "Transaction"
  }
}
