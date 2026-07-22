# Eraser Diagram Prompt: Game Backend Architecture 2026

**Copy the text below into Eraser to generate the updated architecture diagram.**

---

Create a technical architecture diagram for a globally distributed game backend on AWS.

## Layout

**Left side - Entry:**
- Global Users (icon)
- AWS Global Accelerator (purple box) with:
  - 2 Static IPs: 52.223.33.101, 35.71.152.52
  - DNS: a9e9a1dd852db70bc.awsglobalaccelerator.com
  - Health Check Path: /api/health
  - Arrows labeled "Health Check" pointing to each region

**Middle - Regional VPCs (show active + configured regions):**

Region 1: **ap-south-1 (Mumbai, India)**
- VPC with subnets
- Application Load Balancer (ALB) - NOT NLB - named k8s-gamebackendgroup-*
- EKS Cluster (green box):
  - HPA (Horizontal Pod Autoscaler)
  - Node Group: 2-3 t3.medium
  - Game Pods: 2-15 replicas
  - Redis StatefulSet (in-cluster)
- ALB forwards traffic to Game Pods

Region 2: **us-east-1 (N. Virginia)**
- Same structure as India: VPC, ALB, EKS, Game Pods, Redis

Region 3: **us-west-1 (California)**
- Same structure: VPC, ALB, EKS, Game Pods, Redis

Region 4: **eu-central-1 (Frankfurt)**
- Same structure (configured region)
- Mark as: **Ready / Endpoint not active yet**

Region 5: **ap-northeast-2 (Seoul)**
- Same structure (configured region)
- Mark as: **Ready / Endpoint not active yet**

Region 6: **ap-southeast-1 (Singapore)**
- Same structure (configured region)
- Mark as: **Ready / Endpoint not active yet**

**Right side - Database & GameLift:**
- MongoDB Atlas (orange box):
  - Primary: ap-south-1 (M10)
  - Secondary: eu-west-1 (M10)
  - Tertiary: ap-southeast-2 (M10)
  - "VPC Peering (Encrypted)" dotted lines from each EKS region to Atlas

- GameLift FlexMatch (ap-northeast-2 / Seoul):
  - Central matchmaking service
  - Arrow from Game Pods (all regions) to GameLift

## Flow
1. Global Users → Global Accelerator
2. Global Accelerator → ALB in nearest healthy **active** region (India, N.Virginia, or California)
3. ALB → Game Pods in EKS
4. Game Pods → MongoDB Atlas (via VPC peering)
5. Game Pods → GameLift FlexMatch (Seoul) for matchmaking

## Key Labels
- Use "ALB" not "NLB" for load balancers
- Health check: /api/health
- Active regions: ap-south-1, us-east-1, us-west-1
- Configured regions: eu-central-1, ap-northeast-2, ap-southeast-1
- External Secrets Operator pulls from AWS Secrets Manager
