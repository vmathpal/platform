# GitHub Enterprise equivalent of azuredevops.tf — same repo set, same
# ownership boundaries, same policy intent, different resource shapes.
# Useful side-by-side if your org runs the hybrid mentioned earlier
# (GitHub for code + Advanced Security, Azure Boards for work tracking).

resource "github_team" "platform" {
  name        = "platform-engineering"
  description = "Owns platform-infra and platform-gitops"
}

resource "github_team" "app_dev" {
  name        = "application-developers"
  description = "Owns individual service-* repositories"
}

resource "github_repository" "repos" {
  for_each    = var.repositories
  name        = each.key
  description = each.value.description
  visibility  = "internal" # not public; "private" if the org has no internal-repo tier

  # GitHub Advanced Security — secret scanning + push protection catches
  # committed credentials before they ever land in history.
  # PCI Req 3.5 / 6.3.
  security_and_analysis {
    secret_scanning {
      status = "enabled"
    }
    secret_scanning_push_protection {
      status = "enabled"
    }
  }

  vulnerability_alerts = true
  delete_branch_on_merge = true
}

resource "github_branch_protection" "main" {
  for_each      = var.repositories
  repository_id = github_repository.repos[each.key].node_id
  pattern       = "main"

  required_pull_request_reviews {
    required_approving_review_count = each.value.min_reviewers
    require_code_owner_reviews       = true
    dismiss_stale_reviews             = true
  }

  required_status_checks {
    strict   = true
    contexts = ["ci/build"] # matches the check name published by each repo's GitHub Actions workflow
  }

  enforce_admins         = true
  require_signed_commits = true # PCI Req 6.4 / commit provenance
  allows_force_pushes     = false
  allows_deletions         = false
}

resource "github_team_repository" "platform_access" {
  for_each   = { for k, v in var.repositories : k => v if v.owner_team == "platform" }
  team_id    = github_team.platform.id
  repository = github_repository.repos[each.key].name
  permission = "push"
}

resource "github_team_repository" "app_dev_access" {
  for_each   = { for k, v in var.repositories : k => v if v.owner_team == "app-dev" }
  team_id    = github_team.app_dev.id
  repository = github_repository.repos[each.key].name
  permission = "push"
}

resource "github_team_repository" "app_dev_read_gitops" {
  team_id    = github_team.app_dev.id
  repository = github_repository.repos["platform-gitops"].name
  permission = "pull" # read-only — see azuredevops.tf comment for the reasoning
}

# CODEOWNERS pushed as code so review routing itself is version-controlled,
# not a manually-maintained file someone forgets to update.
resource "github_repository_file" "codeowners" {
  for_each            = var.repositories
  repository          = github_repository.repos[each.key].name
  branch              = "main"
  file                = "CODEOWNERS"
  content             = each.value.owner_team == "platform" ? "* @your-enterprise-org/platform-engineering\n" : "* @your-enterprise-org/application-developers\n"
  commit_message      = "chore: add CODEOWNERS via repo-bootstrap"
  overwrite_on_create = true
}
