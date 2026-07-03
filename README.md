# Cloud Native DevOps Showcase

A multi-tier "hello world" application (Flask API + PostgreSQL + nginx/static
frontend) packaged with everything needed to run it across five environments
(`dev`, `test`, `perf`, `staging`, `production`) on AWS:

- **App** — `devops-showcase/app/` (Docker Compose for local, containers for prod)
- **Infrastructure as Code** — `devops-showcase/terraform/` (VPC, EKS, RDS, ECR, S3)
- **Kubernetes** — `devops-showcase/k8s/` (Kustomize base + per-env overlays)
- **CI/CD** — `.github/workflows/` (infra pipeline + service pipeline)
- **Docs** — `devops-showcase/docs/`

See [`devops-showcase/README.md`](devops-showcase/README.md) for the full
task-by-task walkthrough and run instructions.

## Quick start (local)

```bash
cd devops-showcase/app
docker compose up --build
# Frontend:        http://localhost:8080
# Backend health:  http://localhost:5000/health
# Hello endpoint:  http://localhost:5000/api/hello
# Messages board:  http://localhost:5000/api/messages
```

## Verification status

Every layer below was built and exercised locally before publishing:

| Check | Command | Result |
|---|---|---|
| Backend unit tests | `pytest` | 3 passed |
| App end-to-end | `docker compose up` + curl/browser | frontend → API → Postgres all 200, messages board persists rows |
| Terraform format | `terraform fmt -check -recursive` | clean |
| Terraform validate | `terraform validate` (all 5 envs) | valid |
| Kustomize render | `kustomize build overlays/<env>` (all 5) | renders, correct per-env namespace/replicas |

## Fixes applied during review

This repo is a corrected fork of an earlier draft. Three defects were found by
actually running each layer, and fixed:

1. **App: `/api/messages` returned HTTP 500 in the container.** The schema was
   only created under `if __name__ == "__main__"`, which never runs under the
   container's gunicorn entrypoint, so the `messages` table never existed.
   Fixed with a lazy `ensure_db()` on first DB access (keeps the unit tests
   database-free). — `devops-showcase/app/backend/app.py`

2. **Kubernetes: all five Kustomize overlays failed to build.** The base
   hardcoded `namespace: showcase` on every resource, so the overlays'
   name-only patches (`Deployment/backend`, etc.) had no matching target
   (`no matches for Id Deployment.v1.apps/backend.[noNs]`). This also broke
   every deploy job in the service pipeline. Fixed by making the base
   namespace-agnostic and letting each overlay own the namespace. —
   `devops-showcase/k8s/base/`

3. **CI: the infra pipeline failed on its first step.** Several `.tf` files were
   not `terraform fmt`-clean, so `terraform fmt -check -recursive` (step 1 of
   the infra pipeline) exited non-zero. Fixed by formatting all modules and
   environments.

Minor hardening also applied: removed the obsolete `version:` key from
`docker-compose.yml`.
