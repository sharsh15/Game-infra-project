# Multi-Region Game Backend on AWS EKS

Production-style Infrastructure as Code for a low-latency game API across **6 AWS regions**, fronted by **Global Accelerator**, protected by **WAF**, and observed with **CloudWatch + ADOT**.

> Portfolio / reference repository. Account IDs, ARNs, and secrets are placeholders. Do not use as-is against a real account without filling your own values.

---

## Architecture

```
Unity / Admin clients
        │
        ▼
AWS Global Accelerator  (+ Shield Standard)
        │
        ├─► ap-south-1      (India)      ── EKS + ALB + WAF
        ├─► us-east-1       (N. Virginia)
        ├─► eu-central-1    (Frankfurt)
        ├─► ap-northeast-2  (Seoul)
        ├─► ap-southeast-1  (Singapore)
        └─► us-west-1       (California)

Per region: VPC → EKS → game-backend (HPA) → ALB Ingress
Secrets: AWS Secrets Manager → External Secrets Operator
Observability: Fluent Bit + ADOT → CloudWatch (Container Insights + custom metrics)
CI/CD: Jenkins → SonarQube → Docker build → ECR → multi-region deploy
```

Open `ARCHITECTURE-ERASER-DIAGRAM.eraser` in [Eraser](https://app.eraser.io) for the full diagram-as-code.

---

## What this repo demonstrates

| Area | Implementation |
|------|----------------|
| **IaC** | Terraform for VPC, EKS, IRSA, ALB Controller IAM, WAF, CloudWatch dashboards/alarms |
| **Multi-region** | Six regional stacks + `terraform-Global` (Global Accelerator) |
| **Kubernetes** | Deployment, Service, Ingress (ALB), HPA, Cluster Autoscaler |
| **Secrets** | Secrets Manager + External Secrets Operator (no secrets in git) |
| **Security** | WAF on every ALB, private subnets, IRSA, ECR scan-on-push |
| **Observability** | CloudWatch Container Insights, ADOT metrics, Terraform dashboards |
| **CI/CD** | Jenkins pipeline with quality gates and multi-region rollout |

---

## Repository layout

```
terraform-India/          # Full regional stack (example region)
terraform-N.Virginia/     # Same pattern — other regions
terraform-Frankfurt/
terraform-Seoul/
terraform-Singapore/
terraform-California/
terraform-Global/         # Global Accelerator
terraform-ECR/            # Container registry
terraform-modules/        # Shared modules
k8s/                      # App + controllers manifests
secrets-migration/        # Placeholder bootstrap for Secrets Manager
Jenkinsfile               # CI/CD pipeline
DEPLOYMENT-AND-TEARDOWN-GUIDE.txt
documents/                # Runbooks and guides
```

---

## Deploy overview (sanitized)

1. **Phase 0** — ECR (`terraform-ECR`)
2. **Phase 1** — Regional infra + WAF (`terraform-<Region>`)
3. **Phase 1.5** — Secrets Manager (placeholders in `secrets-migration/`)
4. **Phase 2–4** — kubectl, controllers, app + Ingress
5. **Phase 4.5–4.6** — Attach WAF; Global Accelerator
6. **Phase 5** — CloudWatch / ADOT monitoring
7. **Phase 6** — Health checks

Full runbook: [`DEPLOYMENT-AND-TEARDOWN-GUIDE.txt`](./DEPLOYMENT-AND-TEARDOWN-GUIDE.txt)

Quick commands: [`QUICK-COMMANDS.md`](./QUICK-COMMANDS.md)

---

## Tech stack

`AWS` `EKS` `Terraform` `Kubernetes` `Docker` `Jenkins` `Helm` `ALB` `WAF` `Global Accelerator` `CloudWatch` `ADOT` `External Secrets` `IRSA`

---

## Security notes (portfolio)

- Real credentials were **removed** before publishing.
- Replace `YOUR_AWS_ACCOUNT_ID` and other placeholders before any apply.
- Never commit `*.tfstate`, `terraform.tfvars`, or filled secret manifests.
- Prefer IRSA + Secrets Manager over long-lived keys in pods.

---

## Author

Built as production infrastructure for a multiplayer game backend. Shared here as a DevOps / Cloud portfolio piece.
