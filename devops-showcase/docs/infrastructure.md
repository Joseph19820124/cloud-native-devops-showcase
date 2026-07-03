# Infrastructure Design

Provisioned with Terraform (`terraform/`) on AWS. The same set of modules is
instantiated once per environment (`dev`, `test`, `perf`, `staging`,
`production`) under `terraform/environments/<env>`, each with its own state
file, sizing, and (for staging/production) Multi-AZ / deletion protection.

```mermaid
flowchart TB
    subgraph AWS Account / Region
        subgraph VPC["VPC (per environment, distinct CIDR)"]
            IGW[Internet Gateway]

            subgraph Public Subnets
                NAT[NAT Gateway]
                ALB[Application Load Balancer<br/>via AWS Load Balancer Controller]
            end

            subgraph Private Subnets
                EKS[EKS Cluster<br/>managed node group]
                RDS[(RDS PostgreSQL<br/>Multi-AZ for staging/production)]
            end
        end

        ECR[ECR Repositories<br/>frontend / backend]
        S3[(S3 bucket<br/>assets/logs)]
    end

    Internet((Internet)) --> IGW --> ALB --> EKS
    EKS --> RDS
    EKS -. pulls images .-> ECR
    EKS -. private egress .-> NAT --> IGW
```

## Modules (`terraform/modules/`)

| Module | Creates |
|---|---|
| `network` | VPC, public/private subnets across 2 AZs, IGW, NAT gateway(s), route tables |
| `eks` | EKS control plane + managed node group + IAM roles |
| `rds` | PostgreSQL instance, subnet group, security group scoped to the VPC CIDR |
| `ecr` | Immutable, scan-on-push ECR repos for `frontend` and `backend`, with a lifecycle policy expiring untagged images |
| `s3` | Encrypted, versioned, private bucket for assets/logs |

## Environment sizing

| Env | Nodes (min/desired/max) | Node type | DB class | Multi-AZ | NAT |
|---|---|---|---|---|---|
| dev | 1/2/3 | t3.medium | db.t4g.micro | no | single |
| test | 1/2/3 | t3.medium | db.t4g.micro | no | single |
| perf | 2/4/8 | m6i.large | db.r6g.large | no | per-AZ |
| staging | 2/3/6 | m6i.large | db.r6g.large | yes | per-AZ |
| production | 3/4/10 | m6i.xlarge | db.r6g.xlarge | yes | per-AZ |

## Multi-region / multi-cloud (optional items)

- **Multi-region**: duplicate an environment directory per region (e.g.
  `environments/production-us-west-2`) reusing the same modules with a
  region-specific `backend.tf` key and `aws_region`, as noted in each env's
  `backend.tf`.
- **Multi-cloud**: the module layout mirrors cleanly onto Alicloud
  (`vpc`/`ack`/`rds`/`oss`/`acr` in place of `vpc`/`eks`/`rds`/`s3`/`ecr`) if a
  given environment needs to run on a second provider for DR.

## State backend

Each environment uses an S3 backend with DynamoDB locking
(`terraform/environments/<env>/backend.tf`). The bucket/table
(`showcase-terraform-state` / `showcase-terraform-locks`) are expected to be
bootstrapped once, out of band, before first `terraform init`.
