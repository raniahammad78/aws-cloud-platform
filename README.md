# AWS Cloud Platform — Containerized FastAPI on ECS Fargate

![CI Pipeline](https://github.com/raniahammad78/aws-cloud-platform/actions/workflows/ci.yml/badge.svg)

A production-style cloud infrastructure and CI/CD platform for a containerized **FastAPI + PostgreSQL** service (**Cloud Ticket Tracker API**), provisioned 100% with **Terraform** on AWS (`eu-north-1`) and deployed via **keyless GitHub Actions OIDC**.

---

## Architecture

```mermaid
flowchart TB
    User(["Internet / Client"]) -->|"HTTP :80"| ALB

    subgraph VPC["AWS VPC (10.0.0.0/16) — eu-north-1"]
        subgraph Public["Public Subnets (2 AZs)"]
            ALB["Application Load Balancer"]
            NAT["NAT Gateway"]
        end

        subgraph Private["Private Subnets (2 AZs)"]
            ECS["ECS Fargate<br/>FastAPI Container (:8000)"]
            RDS[("RDS PostgreSQL 16<br/>Private (:5432)")]
        end
    end

    ALB -->|"Port 8000 (ALB SG Only)"| ECS
    ECS -->|"Port 5432 (ECS SG Only)"| RDS
    ECS -->|"Outbound Internet"| NAT
    NAT --> IGW(["Internet Gateway"])

    ECS -.->|"Inject DATABASE_URL"| SM["AWS Secrets Manager"]
    ECS -.->|"Pull Image"| ECR["Amazon ECR"]
    ECS -.->|"Container Logs & Metrics"| CW["CloudWatch Logs & Alarms"]
    CW -.->|"5xx / CPU / Storage Alerts"| SNS["Amazon SNS"]

    GHA(["GitHub Actions CI/CD"]) -.->|"Keyless OIDC Auth"| ECR
    GHA -.->|"Rolling Task Update"| ECS
```

---

## Key Engineering & Security Highlights

* **Network Isolation:** Multi-AZ VPC with public and private subnets. Both ECS Fargate tasks and RDS PostgreSQL run strictly in private subnets with no public IPs; outbound traffic routes through a NAT Gateway.
* **Defense-in-Depth Firewalls:** Chained Security Groups enforce least-privilege traffic (`Internet → ALB:80 → ECS:8000 → RDS:5432`).
* **Zero Hardcoded Secrets:** Terraform generates a random database password and stores the full connection string in **AWS Secrets Manager**, injected directly into the ECS container at runtime via IAM.
* **Keyless CI/CD (AWS OIDC):** GitHub Actions assumes a scoped IAM role using short-lived OIDC tokens restricted to the `main` branch—no static AWS access keys are stored in GitHub.
* **Remote Terraform State:** State is stored encrypted in Amazon S3 with versioning, public access blocking, and native S3 lockfile support (`use_lockfile = true`).
* **Observability & Alerting:** Centralized CloudWatch Logs (7-day retention) plus automated CloudWatch Alarms routed to Amazon SNS for ALB 5xx errors, ECS high CPU, and RDS low storage.

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Application** | Python 3.12, FastAPI, SQLAlchemy, PostgreSQL 16, Pytest |
| **Local Environment** | Docker, Docker Compose, NGINX Reverse Proxy |
| **Cloud & Infrastructure** | AWS (VPC, ALB, ECS Fargate, ECR, RDS, Secrets Manager, IAM, CloudWatch, SNS, S3), Terraform |
| **CI/CD** | GitHub Actions (`ci.yml` + `deploy.yml`), AWS IAM OIDC |

---

## Repository Structure

```text
aws-cloud-platform/
├── .github/workflows/
│   ├── ci.yml               # Automated Pytest (with Postgres service) + Terraform validate
│   └── deploy.yml           # Keyless OIDC build, ECR push & ECS Fargate rolling deploy
├── app/                     # FastAPI application, SQLAlchemy models, Dockerfile & tests
├── infra/
│   ├── versions.tf          # Terraform & AWS/Random providers + S3 remote state backend
│   ├── variables.tf         # Configurable region, naming, CIDR, repo & alert email
│   ├── vpc.tf               # VPC, 2 public + 2 private subnets, IGW, NAT Gateway, routes
│   ├── security.tf          # Layered Security Groups (ALB -> ECS -> RDS)
│   ├── rds.tf               # Private RDS PostgreSQL 16 + Secrets Manager DATABASE_URL
│   ├── alb.tf               # Public Application Load Balancer + /health Target Group
│   ├── ecs.tf               # ECR repo, CloudWatch Logs, IAM roles, ECS Fargate service
│   ├── cicd.tf              # GitHub OIDC identity provider & least-privilege deploy role
│   ├── monitoring.tf        # CloudWatch Alarms (5xx, CPU, Storage) + SNS notifications
│   └── outputs.tf           # Live ALB URL, ECR repo URL, RDS endpoint, Role & SNS ARNs
├── nginx/                   # Local NGINX reverse proxy config
└── docker-compose.yml       # Local multi-container stack (NGINX + FastAPI + PostgreSQL)
```

---

## Quick Start

### 1. Run Locally with Docker Compose

```bash
cp .env.example .env
docker compose up --build
```

* **API Health:** `http://localhost/health`
* **Swagger Docs:** `http://localhost/docs`

### 2. Provision AWS Infrastructure with Terraform

```bash
cd infra
terraform init
terraform plan
terraform apply
```

*(Optional)* Pass an email address at deploy time to subscribe to CloudWatch SNS alerts:

```bash
terraform apply -var="alert_email=you@example.com"
```

### 3. Automated Deployment via GitHub Actions

1. Copy the `github_actions_role_arn` output from `terraform apply`.
2. Add it as a repository secret named `AWS_ROLE_ARN` in **GitHub → Settings → Secrets and variables → Actions**.
3. Run **Actions → CD - Build & Deploy to AWS ECS → Run workflow**.

### 4. Tear Down (Cost Control)

Because NAT Gateways, ALBs, ECS tasks, and RDS instances accrue hourly charges while active, tear down the stack whenever testing finishes:

```bash
cd infra
terraform destroy
```