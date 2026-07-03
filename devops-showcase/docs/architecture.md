# Application Architecture

Three-tier "hello world" application used as the demo workload for this showcase.

```mermaid
flowchart LR
    User((User Browser))

    subgraph Web Tier
        FE[Frontend<br/>nginx + static HTML/JS]
    end

    subgraph App Tier
        BE[Backend API<br/>Flask + Gunicorn]
    end

    subgraph Data Tier
        DB[(PostgreSQL<br/>Amazon RDS)]
    end

    S3[(S3 bucket<br/>static assets / logs)]

    User -->|HTTPS| FE
    FE -->|"/api/* proxied"| BE
    BE -->|SQL| DB
    FE -. optional static assets .-> S3
```

## Components

| Component | Tech | Responsibility |
|---|---|---|
| Frontend | nginx (unprivileged) serving static HTML/JS | Renders the UI, calls the backend REST API |
| Backend | Flask + Gunicorn | `/health`, `/ready`, `/api/hello`, `/api/messages` (GET/POST) |
| Data store | PostgreSQL (RDS) | Persists submitted messages |
| Object storage | S3 | Placeholder for static assets / build artifacts / logs |

## Local development

```bash
cd devops-showcase/app
docker compose up --build
# frontend: http://localhost:8080
# backend:  http://localhost:5000/api/hello
```

## Request flow

1. Browser loads the frontend over HTTPS (via the ALB Ingress in cluster deployments).
2. Frontend JS calls `/api/hello` and `/api/messages` on the same origin; nginx proxies
   `/api/*` to the backend Service.
3. Backend reads/writes the `messages` table in PostgreSQL over the private subnet.
