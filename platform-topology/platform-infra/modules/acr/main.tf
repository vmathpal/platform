# Premium ACR: private endpoint only, no anonymous pull, retention policy
# on untagged manifests, geo-replication left to environment-specific
# override. Image signing/trust is enforced in the pipeline (cosign),
# not in this module — ACR content-trust is a legacy feature being
# phased out in favor of Notary v2 / cosign-based verification in AKS.

resource "azurerm_container_registry" "this" {
  name                = "acr${var.environment}${substr(md5(var.resource_group_name), 0, 6)}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  sku                  = "Premium"
  admin_enabled        = false

  public_network_access_enabled = false

  retention_policy {
    days    = 30
    enabled = true
  }

  tags = var.tags
}

resource "azurerm_private_endpoint" "acr" {
  name                = "pe-acr-${var.environment}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  subnet_id            = var.private_endpoint_subnet_id
  tags                 = var.tags

  private_service_connection {
    name                           = "psc-acr"
    private_connection_resource_id = azurerm_container_registry.this.id
    subresource_names               = ["registry"]
    is_manual_connection             = false
  }
}

resource "azurerm_monitor_diagnostic_setting" "acr" {
  name                       = "diag-acr-${var.environment}"
  target_resource_id         = azurerm_container_registry.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "ContainerRegistryRepositoryEvents"
  }
  enabled_log {
    category = "ContainerRegistryLoginEvents"
  }
  metric {
    category = "AllMetrics"
  }
}
