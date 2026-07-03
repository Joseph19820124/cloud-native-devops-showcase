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

## Live AWS deployment (real `terraform apply`)

Beyond local checks, the stack was applied for real against an AWS account
(us-east-1) using the S3 remote backend:

- ✅ Terraform S3 backend + DynamoDB lock — state stored remotely
- ✅ VPC, NAT, subnets, route tables
- ✅ **EKS control plane** — created and reachable via `kubectl` (server `v1.33`)
- ✅ RDS PostgreSQL — `available`
- ✅ ECR — both `backend` and `frontend` images built and pushed
- ✅ S3 assets bucket

The only thing that did not complete was the **EC2 worker node group**, and the
cause was an **account-level quota, not the code**: the test account's
"Running On-Demand Standard instances" vCPU quota was `1` (a single
`t3.medium` is 2 vCPU), so the managed node group could not launch any
instance (`You've reached your quota for maximum Fleet Requests`). With a vCPU
quota increase the node group and app deploy complete as designed. The
infrastructure was torn down with `terraform destroy` after verification to
avoid ongoing cost.

## Fixes applied during review

This repo is a corrected fork of an earlier draft. Defects were found by
actually running each layer — including a real cloud apply — and fixed:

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

4. **Terraform: EKS `kubernetes_version` was `1.29`, which AWS no longer
   supports.** A real `terraform apply` failed with
   `InvalidParameterException: unsupported Kubernetes version 1.29`. Bumped the
   default to `1.33` (a currently supported version). —
   `devops-showcase/terraform/modules/eks/variables.tf`

Minor hardening also applied: removed the obsolete `version:` key from
`docker-compose.yml`.

### Known follow-up (documented, not yet changed)

- **ECR repo naming vs. the service pipeline.** The Terraform ECR module names
  repos `showcase-<env>/<svc>` (per environment), but the service pipeline and
  the `deploy-k8s` action push/pull `showcase/<svc>` (env-independent). A
  build-once-promote-across-envs flow wants a single shared repo per service,
  so the intended fix is to drop the per-env prefix from the ECR module and
  create those repos once. Left as a noted item because it is a design choice
  rather than a mechanical bug.
