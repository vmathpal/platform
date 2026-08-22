# platform-gitops

The only repository ArgoCD watches. Contains a single shared "golden path"
Helm chart (`charts/microservice`) reused by every service via its own
values file, plus the ArgoCD `Application`/`ApplicationSet` definitions
that wire services to environments.

## Why one shared chart instead of one chart per service

Three services with near-identical Deployment/Service/HPA shapes don't
need three chart copies to maintain in lockstep. A shared chart means a
platform-team fix (e.g. adding a NetworkPolicy, changing the liveness
probe pattern) lands for every service in one PR instead of three. When a
service's needs genuinely diverge (a sidecar, a different probe path), add
a per-service template override rather than forking the whole chart.

## How a change lands here

Nobody edits this repo's `services/*/values-*.yaml` image tag by hand.
CI in the corresponding `service-*` repo bumps it automatically via PR
after a successful build+scan+push (see `service-*/pipelines/azure-pipelines.yml`).
Everything else in this repo (chart templates, resource limits, replica
counts) goes through normal human-reviewed PRs — platform team required
on chart changes, either team on values changes for their own service.

## No manual kubectl in production

ArgoCD's `syncPolicy.automated.selfHeal: true` (see `argocd/applicationset.yaml`)
means any manual `kubectl edit` against a resource ArgoCD owns gets
reverted on the next reconcile loop. This is deliberate — it's the
enforcement mechanism behind "GitOps is the only path to prod."
