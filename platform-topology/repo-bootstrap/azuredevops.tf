# Provisions the four repos in Azure Repos with branch policies enforced
# as code — no repo settings changed by hand after this applies.
# PCI Req 6.4 / 8.1 — access control and change management as code.

data "azuredevops_project" "this" {
  name = var.azuredevops_project_name
}

data "azuredevops_group" "platform_team" {
  project_id = data.azuredevops_project.this.id
  name       = "Platform Engineering"
}

data "azuredevops_group" "app_dev_team" {
  project_id = data.azuredevops_project.this.id
  name       = "Application Developers"
}

resource "azuredevops_git_repository" "repos" {
  for_each   = var.repositories
  project_id = data.azuredevops_project.this.id
  name       = each.key

  initialization {
    init_type = "Clean"
  }
}

# Required PR reviewers — number varies by repo (platform repos need
# two approvers, service repos need one).
resource "azuredevops_branch_policy_min_reviewers" "min_reviewers" {
  for_each   = var.repositories
  project_id = data.azuredevops_project.this.id

  settings {
    reviewer_count     = each.value.min_reviewers
    submitter_can_vote = false
    scope {
      repository_id = azuredevops_git_repository.repos[each.key].id
      repository_ref = "refs/heads/main"
      match_type      = "Exact"
    }
  }
}

# No merge without a passing build — ties directly into each repo's own
# CI pipeline (build validation), same requirement discussed earlier
# around "why don't I see PR tasks running".
resource "azuredevops_branch_policy_build_validation" "build_validation" {
  for_each   = var.repositories
  project_id = data.azuredevops_project.this.id

  settings {
    display_name        = "CI must pass"
    build_definition_id  = 0 # set to the actual pipeline ID once created — see repo-bootstrap/README.md ordering note
    valid_duration       = 720
    scope {
      repository_id  = azuredevops_git_repository.repos[each.key].id
      repository_ref = "refs/heads/main"
      match_type      = "Exact"
    }
  }
}

resource "azuredevops_branch_policy_comment_resolution" "comments_resolved" {
  for_each   = var.repositories
  project_id = data.azuredevops_project.this.id

  settings {
    scope {
      repository_id  = azuredevops_git_repository.repos[each.key].id
      repository_ref = "refs/heads/main"
      match_type      = "Exact"
    }
  }
}

# Ownership boundary: platform team gets Contribute on platform-* repos;
# app-dev team gets Contribute only on their own service repo, and merely
# Read on platform-gitops (so they can see how their service is deployed
# without being able to change it directly — changes flow through the
# automated PR from CI, or a reviewed manual PR).
resource "azuredevops_git_permissions" "platform_repo_access" {
  for_each      = { for k, v in var.repositories : k => v if v.owner_team == "platform" }
  project_id    = data.azuredevops_project.this.id
  repository_id = azuredevops_git_repository.repos[each.key].id
  principal     = data.azuredevops_group.platform_team.id

  permissions = {
    GenericContribute = "Allow"
    ForcePush          = "Deny"
    DeleteRepository    = "Deny"
  }
}

resource "azuredevops_git_permissions" "service_repo_access" {
  for_each      = { for k, v in var.repositories : k => v if v.owner_team == "app-dev" }
  project_id    = data.azuredevops_project.this.id
  repository_id = azuredevops_git_repository.repos[each.key].id
  principal     = data.azuredevops_group.app_dev_team.id

  permissions = {
    GenericContribute = "Allow"
    ForcePush          = "Deny"
    DeleteRepository    = "Deny"
  }
}

resource "azuredevops_git_permissions" "app_dev_read_gitops" {
  project_id    = data.azuredevops_project.this.id
  repository_id = azuredevops_git_repository.repos["platform-gitops"].id
  principal     = data.azuredevops_group.app_dev_team.id

  permissions = {
    GenericRead        = "Allow"
    GenericContribute   = "Deny" # changes only via CI's scoped PR-creation identity, or a reviewed manual PR
  }
}
