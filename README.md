# Multi-Region Game Backend on AWS EKS

**DevOps / Cloud portfolio project** — production-style infrastructure for a multiplayer game API that must stay fast for players worldwide.

| | |
|---|---|
| **Problem** | Game clients need low latency in many countries; a single-region API is too slow and is a single point of failure. |
| **Solution** | Same backend deployed in **6 AWS regions**, reached through **one Global Accelerator endpoint**, with **WAF**, **auto-scaling**, and **CloudWatch** observability. |
| **My role** | Designed and implemented the IaC, Kubernetes manifests, CI/CD pipeline, secrets flow, and monitoring. |

> Account IDs, ARNs, and secrets in this repo are **placeholders**. Safe to browse for learning / portfolio review.

---

## Architecture at a glance

<p align="center">
  <img src="docs/architecture-overview.png" alt="Multi-region game backend architecture" width="900"/>
</p>

<p align="center"><em>Conceptual overview — players → Global Accelerator → regional EKS → shared data plane.</em></p>

### High-level traffic flow (this repo)

```mermaid
flowchart TB
  subgraph Clients
    U[Unity mobile clients]
    A[Admin panel]
  end

  GA[AWS Global Accelerator<br/>+ Shield Standard]

  subgraph Regions["6 identical regional stacks"]
    direction LR
    R1[ap-south-1<br/>India]
    R2[us-east-1<br/>N. Virginia]
    R3[us-west-1<br/>California]
    R4[eu-central-1<br/>Frankfurt]
    R5[ap-northeast-2<br/>Seoul]
    R6[ap-southeast-1<br/>Singapore]
  end

  EXT[(MongoDB Atlas<br/>+ Upstash Redis)]

  U --> GA
  A --> GA
  GA --> R1 & R2 & R3 & R4 & R5 & R6
  R1 & R2 & R3 & R4 & R5 & R6 --> EXT
```

**How it works for a player:** Global Accelerator picks the nearest healthy region → WAF checks the request → ALB routes to `game-backend` pods on EKS → pods talk to shared MongoDB / Redis.

### Inside one region

```mermaid
flowchart LR
  GA[Global Accelerator] --> WAF[AWS WAF]
  WAF --> ALB[Application Load Balancer]
  ALB --> PODS[game-backend pods<br/>HPA 2–15]
  PODS --> SM[Secrets via ESO<br/>from Secrets Manager]
  PODS --> CW[CloudWatch<br/>logs + metrics]
  CA[Cluster Autoscaler] -.-> NODES[EKS node group]
  PODS -.-> NODES
```

### CI/CD pipeline

```mermaid
flowchart LR
  DEV[Git push] --> J[Jenkins]
  J --> SQ[SonarQube<br/>quality gate]
  SQ --> BUILD[Docker build]
  BUILD --> ECR[Amazon ECR]
  ECR --> D1[Deploy region 1]
  ECR --> D2[Deploy region N…]
  D1 & D2 --> HC[Health check<br/>/api/health]
```

---

## What I built (recruiter summary)

| Area | What you’ll find in this repo |
|------|-------------------------------|
| **Infrastructure as Code** | Terraform for VPC, EKS, IRSA, ALB controller IAM, WAF, CloudWatch dashboards & alarms — repeated cleanly per region |
| **Global edge** | AWS Global Accelerator in `terraform-Global/` with regional ALB endpoints |
| **Kubernetes** | Deployment, Service, ALB Ingress, HPA, Cluster Autoscaler |
| **Secrets** | AWS Secrets Manager → External Secrets Operator (no real secrets in git) |
| **Security** | Private subnets, IRSA, WAF on every ALB, ECR image scanning |
| **Observability** | Fluent Bit + ADOT → CloudWatch Container Insights + app metrics |
| **CI/CD** | Jenkinsfile: lint/quality → build → push ECR → multi-region deploy |

### Design decisions worth noticing

- **Multi-region + Global Accelerator** — one DNS/anycast entry for clients; automatic failover if a region is unhealthy  
- **CloudWatch instead of in-cluster Prometheus/Grafana** — less ops surface for monitoring; still get dashboards and alarms as code  
- **Secrets Manager + ESO** — rotate secrets without rebuilding images or committing credentials  
- **Identical regional Terraform stacks** — same pattern in 6 regions; easier to reason about and scale out  

---

## Tech stack

![AWS](https://img.shields.io/badge/AWS-EKS%20%7C%20VPC%20%7C%20ALB%20%7C%20WAF%20%7C%20GA-FF9900?style=flat-square&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?style=flat-square&logo=terraform&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-EKS-326CE5?style=flat-square&logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-ECR-2496ED?style=flat-square&logo=docker&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-CI%2FCD-D24939?style=flat-square&logo=jenkins&logoColor=white)
![CloudWatch](https://img.shields.io/badge/CloudWatch%20%2B%20ADOT-Observability-FF4F8B?style=flat-square)

`Terraform` · `Amazon EKS` · `Kubernetes` · `Helm` · `Docker` · `ECR` · `ALB Ingress` · `AWS WAF` · `Global Accelerator` · `Secrets Manager` · `External Secrets` · `IRSA` · `Jenkins` · `SonarQube` · `CloudWatch` · `ADOT`

---

## Repository map

```text
terraform-India/           ← start here: full regional stack (example)
terraform-N.Virginia/      ← same pattern × other regions
terraform-Frankfurt/
terraform-Seoul/
terraform-Singapore/
terraform-California/
terraform-Global/          ← Global Accelerator
terraform-ECR/             ← container registry
terraform-modules/         ← shared modules (e.g. WAF)
k8s/                       ← app + controller manifests
secrets-migration/         ← Secrets Manager bootstrap (placeholders)
Jenkinsfile                ← CI/CD pipeline
DEPLOYMENT-AND-TEARDOWN-GUIDE.txt
docs/architecture-overview.png
ARCHITECTURE-ERASER-DIAGRAM.eraser   ← diagram-as-code (open in Eraser)
```

---

## Deploy flow (high level)

Phases are automated with Terraform + kubectl/Helm scripts:

0. ECR repository  
1. Regional Terraform (VPC, EKS, WAF, CloudWatch IAM)  
1.5 Secrets Manager (placeholders only in this public repo)  
2–4 Controllers + application + ALB Ingress  
4.5–4.6 Attach WAF → wire Global Accelerator  
5 CloudWatch / ADOT monitoring  
6 Verify `/api/health`

Full runbook: [`DEPLOYMENT-AND-TEARDOWN-GUIDE.txt`](./DEPLOYMENT-AND-TEARDOWN-GUIDE.txt)  
Quick commands: [`QUICK-COMMANDS.md`](./QUICK-COMMANDS.md)

---

## Security (how this public repo was prepared)

- Real credentials, private keys, and live ARNs were **removed or replaced with placeholders**  
- `*.tfstate` and `terraform.tfvars` are gitignored  
- Prefer IRSA + Secrets Manager over long-lived keys in pods  

---

## Explore in 5 minutes

1. Skim this README + the architecture image above  
2. Open `terraform-India/` — see how a full region is defined  
3. Open `terraform-Global/global-accelerator.tf` — edge / multi-region entry  
4. Open `k8s/game-backend-deployment.yaml` + `k8s/hpa.yaml` — app + scaling  
5. Open `Jenkinsfile` — end-to-end pipeline  

---

## Author

**Harsh** — DevOps / Cloud engineer focused on AWS, Kubernetes, and infrastructure automation.

If you’re hiring for DevOps, SRE, or Cloud roles and want more detail on trade-offs (cost, latency, failover), I’m happy to walk through this design.
