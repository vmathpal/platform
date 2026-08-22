variable "azuredevops_project_name" {
  type    = string
  default = "PlatformEngineering"
}

variable "github_org" {
  type    = string
  default = "your-enterprise-org"
}

# Single source of truth for what repos exist and who owns each —
# both provider files iterate over this same map so Azure Repos and
# GitHub stay consistent if you ever run both.
variable "repositories" {
  type = map(object({
    description  = string
    owner_team   = string # "platform" or "app-dev"
    min_reviewers = number
  }))
  default = {
    "platform-infra" = {
      description   = "Terraform for AKS, ACR, Key Vault, Log Analytics, DBs, Managed Identities"
      owner_team    = "platform"
      min_reviewers = 2
    }
    "platform-gitops" = {
      description   = "Helm charts + ArgoCD Application manifests — the only thing ArgoCD watches"
      owner_team    = "platform"
      min_reviewers = 2
    }
    "service-dotnet-service" = {
      description   = "Orders microservice (.NET 8)"
      owner_team    = "app-dev"
      min_reviewers = 1
    }
    "service-python-service" = {
      description   = "Payments microservice (Python/FastAPI)"
      owner_team    = "app-dev"
      min_reviewers = 1
    }
    "service-java-service" = {
      description   = "Claims microservice (Java/Spring Boot)"
      owner_team    = "app-dev"
      min_reviewers = 1
    }
  }
}
