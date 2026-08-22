# Platform topology — five repositories, one enterprise application

This bundles what would, in a real org, be **five separate git
repositories** into one archive for review. Each top-level folder here
maps to one repo:

| Folder | Real repo name | Owner | Contains |
|---|---|---|---|
| `repo-bootstrap/` | `repo-bootstrap` | Platform lead (elevated, rarely-touched) | Meta-IaC: creates the other four repos + their branch policies + security, in Terraform |
| `platform-infra/` | `platform-infra` | Platform team | Terraform: AKS, ACR, Key Vault, Log Analytics, DBs, Managed Identities |
| `platform-gitops/` | `platform-gitops` | Platform team | Shared Helm chart + per-service values + ArgoCD ApplicationSet — the only thing ArgoCD watches |
| `shared-templates/` | `shared-templates` | Platform team | Reusable Azure Pipelines template every service CI references |
| `service-dotnet-service/` | `service-dotnet-service` | App team | Source, Dockerfile, CI-only pipeline |
| `service-python-service/` | `service-python-service` | App team | Source, Dockerfile, CI-only pipeline |
| `service-java-service/` | `service-java-service` | App team | Source, Dockerfile, CI-only pipeline |

## The flow, end to end

1. `repo-bootstrap` runs once (and on future policy changes) to create
   every other repo with branch protection already in place.
2. `platform-infra` provisions the AKS cluster, ACR, Key Vault, etc.
   Cluster bootstrap includes installing ArgoCD itself, then applying
   `platform-gitops/argocd/root-app-of-apps.yaml` by hand exactly once —
   after that, ArgoCD manages everything below it.
3. A developer commits to `service-python-service`. Its CI (referencing
   `shared-templates`) builds, tests, SAST/dependency/image-scans, signs,
   and pushes to ACR — then opens an automated PR against
   `platform-gitops` bumping `services/python-service/values-prod.yaml`.
4. A human (or an auto-complete policy gated by required checks) merges
   that PR. ArgoCD's `ApplicationSet` notices the change and syncs
   `python-service-prod` to match.
5. The updated pod is running in AKS. Nobody ran `kubectl` or `helm
   upgrade` by hand at any point.

## What's still a placeholder

- `repo-bootstrap`'s `build_definition_id = 0` in the branch-validation
  policy — set once each service pipeline exists and has a real ID
  (ordering dependency: pipeline must exist before you can require it).
- Every `workloadIdentity.clientId` in `platform-gitops/services/*` —
  wire to the actual per-service Managed Identity once `platform-infra`
  provisions them (not included in this pass — say the word and I'll add
  a `modules/managed-identity` module with one MI per service, federated
  to each service's AKS ServiceAccount).
- `GITOPS_REPO_URL` / `ACR_NAME` / `GITOPS_PR_PAT` variable group values —
  environment-specific, supplied at pipeline run time, never committed.
