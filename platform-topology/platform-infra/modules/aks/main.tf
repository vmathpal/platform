# Private AKS cluster: no public API server, Azure AD + Kubernetes RBAC,
# Azure Policy add-on, Workload Identity (pods authenticate to Azure
# resources without static credentials), network policy enforced.
# PCI Req 1/7/8 / HIPAA §164.312(a).

resource "azurerm_kubernetes_cluster" "this" {
  name                = "aks-${var.environment}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  dns_prefix           = "aks-${var.environment}"

  private_cluster_enabled             = true
  private_cluster_public_fqdn_enabled = false

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
  }

  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  default_node_pool {
    name                 = "system"
    vm_size               = "Standard_D4s_v5"
    node_count            = 3
    vnet_subnet_id         = var.aks_subnet_id
    only_critical_addons_enabled = true
    upgrade_settings {
      max_surge = "33%"
    }
  }

  network_profile {
    network_plugin    = "azure"
    network_policy    = "calico"
    load_balancer_sku = "standard"
  }

  azure_policy_enabled = true

  oms_agent {
    log_analytics_workspace_id = var.log_analytics_workspace_id
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# Dedicated user node pool for application workloads — kept separate from
# the system pool so CI-triggered ephemeral agent pods (see the pipelines
# discussion) can be isolated with taints if desired.
resource "azurerm_kubernetes_cluster_node_pool" "workloads" {
  name                  = "workloads"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id
  vm_size                = "Standard_D4s_v5"
  node_count             = 3
  vnet_subnet_id          = var.aks_subnet_id

  tags = var.tags
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id          = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}

resource "azurerm_monitor_diagnostic_setting" "aks" {
  name                       = "diag-aks-${var.environment}"
  target_resource_id         = azurerm_kubernetes_cluster.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "kube-audit"
  }
  enabled_log {
    category = "kube-apiserver"
  }
  enabled_log {
    category = "guard"
  }
  metric {
    category = "AllMetrics"
  }
}

# EXTENSION NOTE: for pod-to-pod mTLS (defense in depth beyond network
# policy), add a service mesh (Istio/Linkerd) here. Not included in this
# sample to keep the baseline cluster simple — flag as a follow-up if the
# PCI scope includes east-west traffic encryption requirements.
