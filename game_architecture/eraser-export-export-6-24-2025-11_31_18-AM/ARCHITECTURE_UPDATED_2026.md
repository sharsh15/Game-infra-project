# Game Backend Architecture (Updated 2026)

**Use this document with Eraser to generate the updated architecture diagram.**

---

## 1. Entry Point: AWS Global Accelerator

- **Global Users** connect via a single DNS endpoint or static IPs
- **AWS Global Accelerator**:
  - **DNS**: `a9e9a1dd852db70bc.awsglobalaccelerator.com`
  - **Static IPs**: `52.223.33.101`, `35.71.152.52`
  - **Health Check Path**: `/api/health` (HTTP on port 80)
  - **Traffic**: Routes to nearest healthy region; automatic failover
- **Target Regions** (currently active for testing):
  - **ap-south-1** (Mumbai, India)
  - **us-east-1** (N. Virginia)
  - **us-west-1** (California)
- **Configured but not yet active**: eu-central-1 (Frankfurt), ap-northeast-2 (Seoul), ap-southeast-1 (Singapore)

---

## 2. Regional VPCs

Each region has its own VPC with:

### A. Subnets
- **Public subnets**: ALB, NAT Gateway
- **Private subnets**: EKS worker nodes, game pods

### B. Application Load Balancer (ALB)
- **Type**: ALB (Application Load Balancer), not NLB
- **Created by**: AWS Load Balancer Controller (Kubernetes Ingress)
- **Naming**: `k8s-gamebackendgroup-<hash>-<id>.<region>.elb.amazonaws.com`
- **Ingress class**: `alb`
- **Receives traffic** from Global Accelerator
- **Forwards** to game-backend pods (target-type: IP)

### C. EKS Cluster
- **Node Group**: 2–3 t3.medium instances (Cluster Autoscaler)
- **Game Backend Pods**: 2–15 replicas (HPA: CPU 60%, Memory 70%)
- **Redis**: StatefulSet (1 replica per region, in-cluster)
- **HPA**: Horizontal Pod Autoscaler for game-backend
- **Cluster Autoscaler**: Scales node group based on pod demand

---

## 3. Secrets & Configuration

- **External Secrets Operator**: Syncs from AWS Secrets Manager into Kubernetes
- **Secret Store**: AWS Secrets Manager (currently in ap-south-1; cross-region for others)
- **Secrets**: MongoDB URI, Redis, Firebase, AWS credentials, GameLift, SMTP, CloudFront

---

## 4. Database Layer: MongoDB Atlas

- **Multi-region cluster**:
  - **Primary**: ap-south-1 (M10)
  - **Secondary**: eu-west-1 (M10) or equivalent
  - **Tertiary**: ap-southeast-2 (M10) or equivalent
- **Connectivity**: VPC peering (encrypted) or public endpoint with IP whitelist
- **Access**: Game pods connect via MongoDB URI from AWS Secrets Manager

---

## 5. GameLift (Matchmaking)

- **FlexMatch** deployed in **ap-northeast-2 (Seoul)**
- **Central matchmaking**: All regions send matchmaking requests to Seoul
- **Fleet**: GameLift Fleet in ap-northeast-2
- **Flow**:
  1. Backend (any region) sends matchmaking request to FlexMatch (Seoul)
  2. FlexMatch groups players, selects optimal fleet/region
  3. StartGameSessionPlacement on chosen fleet
  4. Returns Game Session ID and connection details to players
  5. Players connect to game session in chosen region

---

## 6. Request Flow

1. **User** → Global Accelerator (DNS or static IP)
2. **Global Accelerator** → Routes to nearest healthy region's **ALB**
3. **ALB** → Forwards to **game-backend pod** in EKS
4. **Game pod** → Queries **MongoDB Atlas** (external) and **Redis** (in-cluster)
5. **Game pod** → For matchmaking, calls **GameLift FlexMatch** (ap-northeast-2)

---

## 7. Diagram Layout (for Eraser)

```
[Global Users]
      |
      v
[AWS Global Accelerator]
  - Static IPs: 52.223.33.101, 35.71.152.52
  - DNS: a9e9a1dd852db70bc.awsglobalaccelerator.com
  - Health Check: /api/health
      |
      | (routes to nearest healthy region)
      |
      +---> [ap-south-1 VPC] ----+---> [ALB: k8s-gamebackendgroup-*]
      |         |                        |
      |         v                        v
      |    [EKS Cluster]            [Game Pods 2-15]
      |    - Node Group              [Redis StatefulSet]
      |    - HPA                     [External Secrets]
      |
      +---> [us-east-1 VPC] ----+---> [ALB]
      |         (same structure)
      |
      +---> [us-west-1 VPC] ----+---> [ALB]
                (same structure)

[MongoDB Atlas] <---- VPC Peering / Internet ---- [Game Pods (all regions)]
  - Primary: ap-south-1
  - Secondary: eu-west-1
  - Tertiary: ap-southeast-2

[GameLift FlexMatch - ap-northeast-2] <---- Matchmaking API ---- [Game Pods (all regions)]
  - Central matchmaking service
  - Fleet in ap-northeast-2
```

---

## 8. Key Changes from Previous Architecture

| Previous | Current |
|----------|---------|
| Regions: ap-south-1, eu-west-1, ap-southeast-2 | Regions: ap-south-1, us-east-1, us-west-1 (+ Frankfurt, Seoul, Singapore configured) |
| NLB (Network Load Balancer) | ALB (Application Load Balancer) via Ingress |
| Health path: /health | Health path: /api/health |
| 3 regions | 6 regions (3 active, 3 ready for deployment) |
| GameLift: eu-east-1, ap-northeast-2 | GameLift Matchmaking: ap-northeast-2 (Seoul) |
| - | External Secrets from AWS Secrets Manager |
| - | Redis in-cluster (StatefulSet) per region |
| - | Global Accelerator DNS: a9e9a1dd852db70bc.awsglobalaccelerator.com |

---

## 9. Components Summary

- **Global Accelerator**: Single entry, geo-routing, failover
- **ALB**: Per-region, created by Ingress, forwards to pods
- **EKS**: Node groups, HPA, Cluster Autoscaler
- **Game Pods**: 2–15 replicas, Node.js backend
- **Redis**: In-cluster StatefulSet per region
- **MongoDB Atlas**: External, multi-region, global cluster
- **GameLift**: FlexMatch in Seoul, fleets as configured
- **Secrets**: AWS Secrets Manager → External Secrets → K8s Secrets
