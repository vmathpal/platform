# Assigns Azure Policy's built-in Regulatory Compliance initiatives for
# PCI DSS v4 and HIPAA/HITRUST, plus a baseline security initiative.
# These initiatives are AUDIT-focused (they report non-compliant resources
# in Microsoft Defender for Cloud's compliance dashboard); they do not by
# themselves block insecure deployments unless you also assign DENY-effect
# custom policies (see the "deny" definitions referenced below).
#
# The built-in initiative IDs below must be looked up per-tenant with:
#   az policy set-definition list --query "[?displayName=='PCI DSS v4']"
#   az policy set-definition list --query "[?displayName=='HIPAA HITRUST 9.2']"
# and substituted — Microsoft occasionally revises these IDs, so hardcoding
# a value here would risk applying a stale or wrong initiative.

variable "scope_id"    { type = string }
variable "environment" { type = string }

variable "pci_dss_initiative_id" {
  description = "Resolve via `az policy set-definition list --query \"[?displayName=='PCI DSS v4']\".id`"
  type        = string
  default     = ""
}

variable "hipaa_initiative_id" {
  description = "Resolve via `az policy set-definition list --query \"[?displayName=='HIPAA HITRUST 9.2']\".id`"
  type        = string
  default     = ""
}

resource "azurerm_subscription_policy_assignment" "pci_dss" {
  count                = var.pci_dss_initiative_id != "" ? 1 : 0
  name                 = "pci-dss-v4-${var.environment}"
  policy_definition_id = var.pci_dss_initiative_id
  subscription_id      = var.scope_id
  description          = "PCI DSS v4.0 regulatory compliance initiative (audit)"
}

resource "azurerm_subscription_policy_assignment" "hipaa" {
  count                = var.hipaa_initiative_id != "" ? 1 : 0
  name                 = "hipaa-hitrust-${var.environment}"
  policy_definition_id = var.hipaa_initiative_id
  subscription_id      = var.scope_id
  description          = "HIPAA HITRUST regulatory compliance initiative (audit)"
}

# Baseline DENY policies that actively block insecure resource creation
# (not just report on it) — these use well-known, stable built-in
# definition IDs that rarely change.
resource "azurerm_resource_group_policy_assignment" "deny_public_storage" {
  name                 = "deny-public-storage-${var.environment}"
  resource_group_id    = var.scope_id
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/34c877ad-507e-4c82-993e-3452a6e0ad3c"
  description          = "Denies storage accounts with public network access enabled"
}

resource "azurerm_resource_group_policy_assignment" "require_tls12" {
  name                 = "require-tls12-${var.environment}"
  resource_group_id    = var.scope_id
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/fe83a0eb-a853-422d-aac2-1bffd182c5d0"
  description          = "Requires minimum TLS 1.2 for storage accounts"
}
