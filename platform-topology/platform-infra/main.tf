resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.compliance_tags
}

module "network" {
  source              = "./modules/network"
  resource_group_name = azurerm_resource_group.this.name
  location             = var.location
  environment          = var.environment
  tags                 = var.compliance_tags
}

module "monitoring" {
  source              = "./modules/monitoring"
  resource_group_name = azurerm_resource_group.this.name
  location             = var.location
  environment          = var.environment
  log_retention_days   = var.log_retention_days
  tags                 = var.compliance_tags
}

module "keyvault" {
  source                     = "./modules/keyvault"
  resource_group_name        = azurerm_resource_group.this.name
  location                    = var.location
  environment                 = var.environment
  private_endpoint_subnet_id  = module.network.private_endpoint_subnet_id
  log_analytics_workspace_id  = module.monitoring.workspace_id
  tags                        = var.compliance_tags
}

module "acr" {
  source                     = "./modules/acr"
  resource_group_name        = azurerm_resource_group.this.name
  location                    = var.location
  environment                 = var.environment
  private_endpoint_subnet_id  = module.network.private_endpoint_subnet_id
  log_analytics_workspace_id  = module.monitoring.workspace_id
  tags                        = var.compliance_tags
}

module "storage" {
  source                     = "./modules/storage"
  resource_group_name        = azurerm_resource_group.this.name
  location                    = var.location
  environment                 = var.environment
  private_endpoint_subnet_id  = module.network.private_endpoint_subnet_id
  log_analytics_workspace_id  = module.monitoring.workspace_id
  key_vault_key_id            = module.keyvault.cmk_key_id
  tags                        = var.compliance_tags
}

module "aks" {
  source                     = "./modules/aks"
  resource_group_name        = azurerm_resource_group.this.name
  location                    = var.location
  environment                 = var.environment
  aks_subnet_id               = module.network.aks_subnet_id
  acr_id                       = module.acr.acr_id
  log_analytics_workspace_id  = module.monitoring.workspace_id
  key_vault_id                = module.keyvault.key_vault_id
  tags                        = var.compliance_tags
}

module "policy" {
  source          = "./modules/policy"
  scope_id        = azurerm_resource_group.this.id
  environment     = var.environment
}
