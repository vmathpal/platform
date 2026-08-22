# shared-templates

In reality this is its own small repo (or a folder in platform-infra),
registered as an Azure DevOps "resource repository" so every service
pipeline can do:

```yaml
resources:
  repositories:
    - repository: templates
      type: git
      name: PlatformEngineering/shared-templates
      ref: refs/heads/main
```

and then reference `template: build-service-template.yml@templates` as
the service pipelines in this sample already do. Centralizing it means a
platform-team fix to the scan/sign/push sequence (e.g. bumping the Trivy
severity threshold) lands for every service pipeline the next time their
pipeline runs — no per-repo copy-paste to keep in sync.
