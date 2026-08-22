terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azuredevops = {
      source  = "microsoft/azuredevops"
      version = "~> 1.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }

  backend "azurerm" {
    # Supplied via -backend-config in the bootstrap pipeline, same
    # pattern as platform-infra. This state is especially sensitive —
    # it controls who can push to every other repo — so it should live
    # in a storage account with even tighter RBAC than the app state.
  }
}

# Auth: AZDO_ORG_SERVICE_URL + AZDO_PERSONAL_ACCESS_TOKEN env vars, or a
# workload-identity-federated service connection — never a PAT committed
# to source control.
provider "azuredevops" {}

# Auth: GITHUB_TOKEN env var (a fine-grained PAT scoped to this org only),
# or GitHub App installation credentials for a non-expiring alternative.
provider "github" {
  owner = var.github_org
}
