environment          = "prod"
location              = "centralindia"
resource_group_name   = "rg-platform-prod"
log_retention_days    = 400

compliance_tags = {
  data_classification = "restricted"
  pci_scope           = "in-scope"
  hipaa_scope         = "in-scope"
  environment         = "prod"
  owner               = "platform-engineering"
}
