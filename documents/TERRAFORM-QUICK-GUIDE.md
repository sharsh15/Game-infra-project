# 🚀 Terraform Infrastructure Quick Guide - India Region

**Quick reference for AWS EKS infrastructure in ap-south-1 (Mumbai)**

---

## 📋 What's Deployed

### Infrastructure Overview
- **EKS Cluster**: `eks_cluster_ap_south_1` (Kubernetes v1.33)
- **Nodes**: 2-5 x t3.medium (2 vCPU, 4GB RAM each)
- **Networking**: VPC (10.0.0.0/16) with 4 subnets across 2 AZs
- **Region**: ap-south-1 (Mumbai, India)
- **Availability Zones**: ap-south-1a, ap-south-1b

### Key Features
✅ Multi-AZ high availability  
✅ Private worker nodes  
✅ Auto-scaling (HPA + Cluster Autoscaler)  
✅ EBS persistent storage  
✅ IRSA for secure AWS access  
✅ Managed add-ons (CoreDNS, metrics-server, EBS CSI)  

---

## 🏗️ Architecture

```
Internet Gateway ─┬─ Public Subnet (ap-south-1a) ─ NAT Gateway
                  │                                      │
                  ├─ Public Subnet (ap-south-1b) ───────┤
                  │                                      ↓
                  └─ Load Balancer                  Private Subnets
                                                          │
                                                    EKS Nodes
                                                    (Application Pods)
```

**Network Breakdown**:
- **VPC**: 10.0.0.0/16
- **Private Subnets**: 10.0.0.0/19, 10.0.32.0/19 (nodes here)
- **Public Subnets**: 10.0.64.0/19, 10.0.96.0/19 (load balancers here)

---

## 🚀 Deployment Commands

### Step 1: Prerequisites
```bash
# Verify tools are installed
terraform --version  # Should be >= 1.0
aws --version
kubectl version --client

# Configure AWS CLI
aws configure
# Enter: Access Key, Secret, Region (ap-south-1)
```

### Step 2: Deploy Infrastructure
```bash
# Navigate to Terraform directory
cd ./terraform-India

# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Deploy (takes ~20-25 minutes)
terraform apply

# Configure kubectl
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1

# Verify cluster
kubectl get nodes
kubectl get pods -A
```

### Step 3: Verify Components
```bash
# Check nodes (should see 2)
kubectl get nodes

# Check add-ons
kubectl get pods -n kube-system

# Check metrics server
kubectl top nodes

# Test storage
kubectl get sc  # Should show gp2 StorageClass
```

---

## 📁 Terraform Files

| File | Purpose |
|------|---------|
| `provider.tf` | AWS, Kubernetes, Helm provider config |
| `vpc.tf` | VPC creation (10.0.0.0/16) |
| `subent.tf` | 4 subnets (2 private, 2 public) |
| `internetgtway.tf` | Internet Gateway |
| `natgtway.tf` | NAT Gateway + Elastic IP |
| `routes.tf` | Route tables and associations |
| `eks.tf` | EKS cluster creation |
| `node.tf` | Worker node group (t3.medium) |
| `addons.tf` | EKS add-ons (CoreDNS, metrics, CSI) |
| `iam-oidc.tf` | OIDC provider for IRSA |
| `iam-ebs-irsa.tf` | EBS CSI driver IAM role |
| `iam-cluster-autoscaler.tf` | Cluster Autoscaler IAM role |
| `iam-test.tf` | Test OIDC role |
| `aws-auth.tf` | Cluster access ConfigMap |
| `output.tf` | Output values |
| `variables.tf` | Input variables |

**Total**: 16 files, ~540 lines of code

---

## 🔐 IAM Roles & IRSA

### What is IRSA?
IAM Roles for Service Accounts - Pods get temporary AWS credentials without storing keys.

### Roles Created
1. **EKS Cluster Role**: Control plane permissions
2. **Node Group Role**: Worker node permissions
3. **EBS CSI Driver Role**: Manage EBS volumes
4. **Cluster Autoscaler Role**: Scale node groups
5. **Test OIDC Role**: Example IRSA setup

### How IRSA Works
```
Pod with ServiceAccount → JWT Token → AWS STS → Temporary Credentials
```

---

## 📈 Auto-Scaling

### HPA (Horizontal Pod Autoscaler)
**Scales Pods**:
- Min: 2 pods
- Max: 15 pods
- Triggers: CPU > 60% or Memory > 70%

**Monitor**:
```bash
kubectl get hpa -n game-app -w
```

### Cluster Autoscaler
**Scales Nodes**:
- Min: 2 nodes
- Max: 5 nodes
- Triggers: Pending pods (insufficient resources)
- Scale-down: After 10 minutes of low utilization

**Monitor**:
```bash
kubectl get nodes -w
kubectl logs -n kube-system -l app=cluster-autoscaler -f
```

---

## 🔧 Common Operations

### View Terraform Outputs
```bash
terraform output                    # All outputs
terraform output eks_cluster_name   # Specific output
terraform output -json > outputs.json
```

### Update kubectl Config
```bash
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1
```

### Scale Node Group Manually
```bash
aws eks update-nodegroup-config \
  --cluster-name eks_cluster_ap_south_1 \
  --nodegroup-name private-nodes-ap-south-1 \
  --scaling-config desiredSize=3,minSize=2,maxSize=5 \
  --region ap-south-1
```

### Update Infrastructure
```bash
# Edit .tf files
terraform plan
terraform apply
```

### Destroy Infrastructure
```bash
terraform destroy  # Takes ~15-20 minutes
```

---

## 🔍 Troubleshooting

### Issue: kubectl Cannot Connect
```bash
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1
aws sts get-caller-identity  # Verify AWS credentials
```

### Issue: Pods Stuck in Pending
```bash
kubectl describe pod <pod-name> -n game-app
kubectl describe nodes  # Check resources
```

### Issue: PVC Stays Pending
```bash
kubectl get pods -n kube-system | grep ebs-csi  # Check CSI driver
kubectl describe pvc <pvc-name> -n game-app
```

### Issue: Nodes Not Joining
```bash
aws eks describe-nodegroup --cluster-name eks_cluster_ap_south_1 --nodegroup-name private-nodes-ap-south-1 --region ap-south-1
kubectl get configmap aws-auth -n kube-system -o yaml
```

### Issue: Terraform State Locked
```bash
terraform force-unlock <LOCK_ID>
```

---

## 💰 Cost Breakdown

### Monthly Costs (Baseline: 2 nodes)

| Resource | Cost |
|----------|------|
| EKS Cluster | $73 |
| 2 x t3.medium Nodes | $60 |
| NAT Gateway | $32 |
| NAT Data Transfer | $5 |
| EBS Volumes | $5 |
| Load Balancer (NLB) | $16 |
| Data Transfer (out) | $5 |
| **Total** | **~$196/month** |

### Cost at Max Scale (5 nodes)
**~$290/month**

### Cost Optimization
- Use **Spot Instances**: Save 70% (risk: termination)
- Use **gp3 Storage**: Save 20% vs gp2
- **Stop Dev/Test** clusters off-hours: Save 50%
- **Reserved Instances**: Save 40-60%

---

## 📊 Resource Summary

### AWS Resources Created
- 1 VPC
- 4 Subnets (2 private, 2 public)
- 1 Internet Gateway
- 1 NAT Gateway + Elastic IP
- 2 Route Tables + 4 Associations
- 1 EKS Cluster
- 1 Node Group (2-5 nodes)
- 5 EKS Add-ons
- 1 OIDC Provider
- 5+ IAM Roles + Policies
- 1 aws-auth ConfigMap

**Total**: ~45 AWS resources

---

## 🎯 Key Outputs

After deployment, get important values:

```bash
terraform output eks_cluster_name
# Output: eks_cluster_ap_south_1

terraform output eks_cluster_endpoint
# Output: https://ABC123.gr7.ap-south-1.eks.amazonaws.com

terraform output vpc_id
# Output: vpc-xxxxxxxxx

terraform output node_group_name
# Output: private-nodes-ap-south-1
```

---

## ✅ Best Practices

### Security
- ✅ Nodes in private subnets (no direct internet access)
- ✅ Use IRSA (no hardcoded AWS credentials)
- ✅ Encrypt EKS etcd at rest
- ✅ Least privilege IAM roles

### High Availability
- ✅ Multi-AZ deployment
- ✅ Multiple replicas for critical services
- ✅ Health checks (liveness, readiness)
- ✅ Pod Disruption Budgets

### Performance
- ✅ Define resource requests/limits
- ✅ Enable HPA for pod scaling
- ✅ Enable Cluster Autoscaler for node scaling
- ✅ Use EBS gp3 for better performance

### Cost Management
- ✅ Right-size instance types
- ✅ Monitor resource usage
- ✅ Scale down during low usage
- ✅ Use Reserved Instances for production

---

## 📝 Quick Reference

### Deployment Timeline
1. VPC & Subnets: 1-2 min
2. NAT Gateway: 2-3 min
3. IAM Roles: 1 min
4. EKS Cluster: 10-12 min
5. Node Group: 5-7 min
6. Add-ons: 2-3 min

**Total**: ~20-25 minutes

### Destruction Timeline
1. Add-ons: 1-2 min
2. Node Group: 3-5 min
3. EKS Cluster: 8-10 min
4. NAT Gateway: 2 min
5. VPC & Networking: 2-3 min

**Total**: ~15-20 minutes

### Important Commands
```bash
# Deploy
terraform init
terraform apply

# Access cluster
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1

# Verify
kubectl get nodes
kubectl get pods -A

# Monitor
kubectl top nodes
kubectl get hpa -n game-app

# Update
terraform plan
terraform apply

# Destroy
terraform destroy
```

---

## 📚 Additional Resources

- **AWS EKS Best Practices**: https://aws.github.io/aws-eks-best-practices/
- **Terraform AWS Provider**: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
- **EKS Workshop**: https://www.eksworkshop.com/
- **Kubernetes Docs**: https://kubernetes.io/docs/

---

**Document Created**: November 5, 2025  
**Version**: 1.0  
**Region**: ap-south-1 (Mumbai, India)  
**Maintained By**: DevOps Team

---

