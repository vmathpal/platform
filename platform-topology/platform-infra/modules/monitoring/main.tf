# Central Log Analytics workspace for control-plane, data-plane, and
# audit logs. PCI Req 10 / HIPAA §164.312(b) — audit controls.

resource "azurerm_log_analytics_workspace" "this" {
  name                = "law-${var.environment}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  sku                  = "PerGB2018"
  retention_in_days    = var.log_retention_days
  tags                 = var.tags
}

# Long-term immutable archive: logs are exported to a WORM-policy storage
# account for retention beyond the Log Analytics window (see storage module).
resource "azurerm_monitor_diagnostic_setting" "activity_log" {
  name                       = "diag-activitylog-${var.environment}"
  target_resource_id         = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  enabled_log {
    category = "Administrative"
  }
  enabled_log {
    category = "Security"
  }
  enabled_log {
    category = "Policy"
  }
}

data "azurerm_subscription" "current" {}
