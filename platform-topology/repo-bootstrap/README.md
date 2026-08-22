# repo-bootstrap

Meta-IaC: this Terraform provisions the *other* repositories (platform-infra,
platform-gitops, and one per microservice) plus their branch policies and
security — it is not part of the application platform itself.

## Bootstrapping order (chicken-and-egg, same pattern as Terraform state)

This configuration's own state backend and initial credentials cannot be
created by itself. In practice:

1. A platform lead creates the storage backend and this repo manually, once,
   with org-owner/admin credentials.
2. This repo's own pipeline runs with a *narrowly scoped* service
   principal / PAT that has exactly "create repo" and "manage branch
   policy" permissions — nothing else.
3. From that point on, changes to repo/branch-policy configuration go
   through normal PR review like any other Terraform change — nobody
   hand-clicks branch protection settings in the UI again.

## Two provider blocks are included

Pick one (or both, if running a genuine GitHub + Azure Boards hybrid):
`azuredevops.tf` for Azure Repos, `github.tf` for GitHub Enterprise. Both
create the same four repositories with equivalent security postures so you
can compare the resource shapes side by side.
