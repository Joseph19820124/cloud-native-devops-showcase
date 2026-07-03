# Pipeline Design

Implemented with GitHub Actions (accepted alternative to Harness CI/CD) at
the repository root so the workflows actually trigger:
`.github/workflows/devops-showcase-service-pipeline.yml` and
`devops-showcase-infra-pipeline.yml`. Both are scoped with `paths:` filters
to `devops-showcase/**` so they never fire on unrelated changes elsewhere in
this repository.

## Service pipeline (Task 3.2, required)

```mermaid
flowchart LR
    A[Push to main<br/>app/** or k8s/** changed] --> B[test<br/>pytest]
    B --> C[build-and-scan<br/>docker build + Trivy scan]
    C --> D[push images to ECR]
    D --> E[deploy-dev<br/>auto]
    E --> F[deploy-test<br/>auto]
    F --> G[deploy-staging<br/>manual approval]
    G --> H[deploy-production<br/>manual approval]
```

- **test**: runs backend unit tests (`pytest`) on every push and PR.
- **build-and-scan**: builds both container images, scans them with Trivy
  (fails the build on CRITICAL/HIGH once findings are triaged — currently
  advisory), then pushes to ECR tagged with the short commit SHA.
- **deploy-\***: each environment is a GitHub Environment. `dev`/`test` run
  automatically after a successful build; `staging`/`production` should have
  required reviewers configured on the Environment (Settings → Environments)
  so promotion needs a human approval — this is the "auto rollback"/gated
  promotion equivalent called out as optional in the test brief, implemented
  here as required-approval gates rather than automated canary analysis.
- Deployment itself is a small composite action
  (`.github/actions/deploy-k8s`) that authenticates to AWS via OIDC
  (`aws-actions/configure-aws-credentials`, no long-lived keys), points
  Kustomize at the freshly-pushed image tags (`kustomize edit set image`),
  and applies `k8s/overlays/<env>`.

## Infra pipeline (Task 3.1, optional)

```mermaid
flowchart LR
    A[PR touches terraform/**] --> B[fmt + validate<br/>all 5 environments]
    B --> C[plan<br/>matrix per environment]
    C -->|merge to main| D[apply<br/>one environment at a time]
    D --> E[staging/production gated<br/>by Environment approval]
```

- `fmt-validate`: `terraform fmt -check` and `terraform validate` (backend
  disabled) for every environment on every PR.
- `plan`: authenticates via OIDC and runs `terraform plan` per environment in
  a matrix, surfaced in the PR for review.
- `apply`: on merge to `main`, applies one environment at a time
  (`max-parallel: 1`) so `production` never applies before `staging` has
  gone out; `staging`/`production` again map to GitHub Environments with
  required reviewers.

## Required repository configuration (not included, since this is a public
showcase repo with no real AWS account attached)

- An OIDC-federated IAM role per pipeline (`AWS_DEPLOY_ROLE_ARN`,
  `AWS_TERRAFORM_ROLE_ARN` secrets) instead of static AWS keys.
- `ECR_REGISTRY` and `DB_PASSWORD` repository/environment secrets.
- Required reviewers on the `staging` and `production` GitHub Environments.
