terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.47"
    }
  }

  # Remote state: use a separate storage account with versioning + soft
  # delete enabled, provisioned once outside this configuration (chicken
  # and egg problem — state storage cannot manage itself).
  backend "azurerm" {
    # resource_group_name, storage_account_name, container_name, key
    # are supplied via -backend-config in the pipeline so the same
    # module works across dev/stage/prod backends without editing code.
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}
