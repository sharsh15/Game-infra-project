# Multi-Region Game Backend Infrastructure Documentation

This document provides a comprehensive overview of the multi-region game backend infrastructure deployed across AWS regions using EKS, Global Accelerator, and other AWS services.

## Architecture Overview

Our game backend is deployed across three AWS regions to provide low-latency access to players worldwide:

1. **Frankfurt** (eu-central-1) - Europe
2. **N. Virginia** (us-east-1) - North America
3. **Seoul** (ap-northeast-2) - Asia

AWS Global Accelerator routes traffic to the nearest healthy endpoint based on player location and endpoint health.

```
                                 ┌─────────────────┐
                                 │                 │
                                 │    Internet     │
                                 │                 │
                                 └────────┬────────┘
                                          │
                                          ▼
                      ┌───────────────────────────────────┐
                      │     AWS Global Accelerator        │
                      │  (Static IPs: 166.117.89.100,     │
                      │        166.117.195.25)            │
                      └─┬─────────────────┬──────────────┬┘
                        │                 │              │
        ┌───────────────┘        ┌────────┘        ┌─────┘
        │                        │                 │
        ▼                        ▼                 ▼
┌───────────────┐      ┌──────────────┐    ┌──────────────┐
│  Frankfurt    │      │  N. Virginia  │    │    Seoul     │
│  EKS Cluster  │      │  EKS Cluster  │    │  EKS Cluster │
│ (eu-central-1)│      │  (us-east-1)  │    │(ap-northeast-2)│
└───────┬───────┘      └──────┬───────┘    └──────┬───────┘
        │                     │                   │
        ▼                     ▼                   ▼
┌───────────────┐      ┌──────────────┐    ┌──────────────┐
│  Network LB   │      │  Network LB  │    │  Network LB  │
└───────┬───────┘      └──────┬───────┘    └──────┬───────┘
        │                     │                   │
        ▼                     ▼                   ▼
┌───────────────┐      ┌──────────────┐    ┌──────────────┐
│  Game Backend │      │ Game Backend │    │ Game Backend │
│  Kubernetes   │      │ Kubernetes   │    │ Kubernetes   │
│  Deployment   │      │ Deployment   │    │ Deployment   │
└───────────────┘      └──────────────┘    └──────────────┘
```

## Infrastructure Components

### 1. AWS Global Accelerator

The AWS Global Accelerator provides two static IP addresses that serve as the entry point for all game traffic worldwide.

**Key Features:**
- Static IP addresses: 166.117.89.100, 166.117.195.25
- DNS name: a79e593e80303f0d5.awsglobalaccelerator.com
- TCP listeners for ports 80 and 443
- Health checks to each regional endpoint
- Flow logs stored in S3 for monitoring and troubleshooting

**Configuration:**
- Health check path: `/api/health`
- Health check interval: 30 seconds
- Threshold count: 3 consecutive failures before marking unhealthy
- Client IP preservation: Disabled (Network Load Balancers don't have security groups)

### 2. Regional EKS Clusters

Each region has its own Amazon EKS cluster with the following configuration:

**Common Configuration:**
- Kubernetes version: Latest stable
- Node type: t3.medium
- Auto-scaling: 1-5 nodes based on demand
- VPC with public and private subnets
- NAT Gateway for outbound internet access
- IAM roles for EKS and node groups

**Region-Specific Details:**
- **Frankfurt (eu-central-1):**
  - VPC CIDR: 10.3.0.0/16
  - Cluster name: eks_cluster_eu_central_1
  - Network Load Balancer: a1670bbbc83cc45bab37ecc72121f969

- **N. Virginia (us-east-1):**
  - VPC CIDR: 10.1.0.0/16
  - Cluster name: eks_cluster_us_east_1
  - Network Load Balancer: a5f94a4d84f974766af204289916a086

- **Seoul (ap-northeast-2):**
  - VPC CIDR: 10.2.0.0/16
  - Cluster name: eks_cluster_ap_northeast_2
  - Network Load Balancer: a21db1637e35f4caea633bb3695b7af1

### 3. Kubernetes Deployments

Each EKS cluster runs identical Kubernetes deployments:

**Game Backend Application:**
- Docker image: harsh1510/game-project_app:v3
- Replicas: Managed by HPA (2-10 pods)
- Resource requests: 512Mi memory, 250m CPU
- Resource limits: 1Gi memory, 500m CPU
- Health checks: Readiness and liveness probes
- Persistent storage: EBS for uploads (using PVC)

**Horizontal Pod Autoscaler (HPA):**
- Min replicas: 2
- Max replicas: 10
- CPU target utilization: 70%
- Memory target utilization: 80%
- Scale-up stabilization window: 60 seconds
- Scale-down stabilization window: 300 seconds

**Database Services:**
- MongoDB StatefulSet:
  - Image: mongo:6
  - Persistent storage: 10Gi EBS volume
  - Resource requests: 512Mi memory, 500m CPU
  - Resource limits: 1Gi memory, 1 CPU

- Redis StatefulSet:
  - Image: redis:7.0-alpine
  - Persistent storage: 5Gi EBS volume
  - Resource requests: 256Mi memory, 200m CPU
  - Resource limits: 512Mi memory, 500m CPU
  - Password authentication enabled

### 4. Network Configuration

**VPC and Subnet Structure:**
- Each region has its own VPC
- Each VPC has public and private subnets across two availability zones
- Internet Gateway for public subnet internet access
- NAT Gateway for private subnet outbound internet access

**Security:**
- Network Load Balancers for external access
- EKS security groups limiting access to necessary ports
- Private subnets for database and application pods
- Public subnets only for load balancers and NAT gateways

### 5. AWS GameLift Integration

The game backend integrates with AWS GameLift for game server hosting and matchmaking:

- **Centralized Matchmaking:** Deployed in ap-northeast-2 (Seoul)
- **GameLift Fleets:** Deployed across all three regions
- **Matchmaking Configuration:** Uses FlexMatch for player grouping
- **Queue Name:** Matchmaking-Queue
- **Matchmaking Config ARN:** arn:aws:gamelift:ap-northeast-2:YOUR_AWS_ACCOUNT_ID:matchmakingconfiguration/Matchmaking-Config

## Deployment and Management

### Infrastructure as Code

All infrastructure is managed using Terraform:

- **Regional Infrastructure:** 
  - `terraform-Frankfurt/`
  - `terraform-N.Virginia/`
  - `terraform-Seoul/`
  - Each contains VPC, subnet, EKS, and node group configurations

- **Global Accelerator:**
  - `terraform-global/`
  - Manages Global Accelerator and endpoint groups

### Kubernetes Resources

Kubernetes resources are defined in YAML files:

- **Deployments:** `game-backend-deployment.yaml`
- **Services:** `game-backend-service.yaml`
- **StatefulSets:** `mongodb-statefulset.yaml`, `redis-statefulset.yaml`
- **ConfigMaps:** `configmap.yaml`
- **Secrets:** `backend-secret.yaml`, `aws-creds.yaml`
- **Autoscaling:** `hpa.yaml`
- **Storage:** `uploads-pvc.yaml`

## Monitoring and Operations

### Health Checks

- Global Accelerator performs health checks on `/api/health` endpoint
- Kubernetes liveness and readiness probes monitor pod health
- EKS cluster health monitored through AWS CloudWatch

### Logs and Metrics

- Global Accelerator flow logs stored in S3
- Application logs collected via CloudWatch
- Metrics available through Kubernetes metrics server and CloudWatch

### Troubleshooting

Common troubleshooting steps:

1. Check Global Accelerator health status
2. Verify regional Network Load Balancer health
3. Inspect Kubernetes pod status and logs
4. Check EKS cluster node health
5. Verify database connectivity

## Security Considerations

- AWS IAM roles with least privilege principle
- Network security with VPC security groups
- Kubernetes RBAC for access control
- Secrets management using Kubernetes secrets
- Encrypted storage for sensitive data

## Disaster Recovery

- Multi-region deployment provides inherent redundancy
- Global Accelerator automatically routes around unhealthy endpoints
- Database backups should be configured for data protection
- Infrastructure as Code enables quick recovery in case of region failure

## Future Enhancements

Potential improvements to consider:

1. Implement AWS WAF for additional security
2. Add CloudFront for static content delivery
3. Implement cross-region database replication
4. Add custom domain with SSL/TLS certificates
5. Implement CI/CD pipeline for automated deployments 