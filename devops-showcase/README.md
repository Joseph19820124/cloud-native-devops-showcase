# Cloud Native DevOps Showcase

A self-contained, multi-tier "hello world" application plus the Infrastructure
as Code, Kubernetes manifests, CI/CD pipelines, and documentation needed to
run it across five environments (`dev`, `test`, `perf`, `staging`,
`production`) on AWS.

This directory is a take-home-style showcase of DevOps practices — it does
not contain, and is not affiliated with, any employer's confidential
material.

## Layout

```
devops-showcase/
├── app/                  # Task 0 — multi-tier hello world app
│   ├── backend/          # Flask REST API (talks to Postgres)
│   ├── frontend/         # nginx + static HTML/JS
│   └── docker-compose.yml
├── terraform/            # Task 1 — Infrastructure as Code (AWS)
│   ├── modules/          # network, eks, rds, ecr, s3
│   └── environments/     # dev, test, perf, staging, production
├── k8s/                  # Task 2 — Kubernetes manifests (Kustomize)
│   ├── base/              # Deployments, Services, Ingress, HPA, cert-manager
│   └── overlays/          # per-environment patches
└── docs/                 # Task 4 — architecture / infra / pipeline diagrams
```

The two GitHub Actions pipelines (Task 3) live at the repository root —
`.github/workflows/devops-showcase-service-pipeline.yml` and
`devops-showcase-infra-pipeline.yml` — because GitHub only discovers
workflows under `<repo-root>/.github/workflows/`. Both are scoped with
`paths:` filters to `devops-showcase/**` so they only trigger on changes
here.

## Task mapping

| Test brief | Implementation |
|---|---|
| Task 0 — pick/build a multi-tier hello world project | `app/` — Flask API + PostgreSQL + static frontend |
| Task 1 — Infrastructure as Code (Terraform, AWS/Alicloud) | `terraform/` — see [docs/infrastructure.md](docs/infrastructure.md) |
| Task 2 — Kubernetes manifests, 5 environments | `k8s/` — Kustomize base + overlays |
| Task 3.1 — infra pipeline (optional) | `.github/workflows/devops-showcase-infra-pipeline.yml` |
| Task 3.2 — service pipeline (required) | `.github/workflows/devops-showcase-service-pipeline.yml` |
| Task 4 — documentation as code | `docs/architecture.md`, `docs/infrastructure.md`, `docs/pipeline.md` |

## Run it locally

```bash
cd devops-showcase/app
docker compose up --build
```

- Frontend: http://localhost:8080
- Backend health check: http://localhost:5000/health
- Backend hello endpoint: http://localhost:5000/api/hello

Backend tests:

```bash
cd devops-showcase/app/backend
pip install -r requirements.txt
pytest
```

## Deploy the infrastructure

```bash
cd devops-showcase/terraform/environments/dev
cp terraform.tfvars.example terraform.tfvars   # fill in a real db_password, don't commit it
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

Repeat per environment (`test`, `perf`, `staging`, `production`) with that
environment's directory — see [docs/infrastructure.md](docs/infrastructure.md)
for sizing differences.

## Deploy the app to Kubernetes

```bash
aws eks update-kubeconfig --name showcase-dev-eks --region us-east-1
kubectl apply -f k8s/base/cert-manager-issuer.yaml   # once per cluster, after cert-manager is installed
kustomize build k8s/overlays/dev | kubectl apply -f -
```

In CI this is handled by the `deploy-k8s` composite action, which also sets
the image tags built by that pipeline run — see
[docs/pipeline.md](docs/pipeline.md).

## Notes

- No real cloud credentials or state are wired up in this repo — the
  pipelines document the intended OIDC-based, secret-free-of-static-keys
  flow, but need an AWS account, an OIDC IAM role, and a couple of repo
  secrets before they'll actually run end-to-end (see the bottom of
  [docs/pipeline.md](docs/pipeline.md)).
- `terraform.tfvars` files (with real values) and `k8s` secrets are
  intentionally not committed; only `.example`/placeholder versions are.
