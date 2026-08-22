variable "environment" {
  description = "Deployment environment (dev, stage, prod)"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "centralindia"
}

variable "resource_group_name" {
  description = "Resource group for this environment's workload resources"
  type        = string
}

variable "compliance_tags" {
  description = "Tags applied to every resource for audit traceability (PCI/HIPAA scope marker, data classification, owner)"
  type        = map(string)
  default = {
    data_classification = "restricted"
    pci_scope           = "in-scope"
    hipaa_scope         = "in-scope"
  }
}

variable "log_retention_days" {
  description = "Log Analytics retention. PCI DSS Req 10.5.1 / common HIPAA audit-control guidance expects at least 1 year online + longer archival."
  type        = number
  default     = 400
}
