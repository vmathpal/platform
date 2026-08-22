output "azuredevops_repo_urls" {
  value = { for k, r in azuredevops_git_repository.repos : k => r.remote_url }
}

output "github_repo_urls" {
  value = { for k, r in github_repository.repos : k => r.html_url }
}
