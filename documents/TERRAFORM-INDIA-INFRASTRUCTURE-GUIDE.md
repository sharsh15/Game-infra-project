# 🌏 Terraform Infrastructure Guide - India Region (ap-south-1)

**Complete documentation for AWS EKS infrastructure deployed in Mumbai (ap-south-1)**

---

## 📋 **Table of Contents**

1. [Overview](#overview)
2. [Network Infrastructure](#network-infrastructure)
3. [EKS Cluster Configuration](#eks-cluster-configuration)
4. [IAM Roles & Permissions](#iam-roles--permissions)
5. [EKS Add-ons](#eks-add-ons)
6. [Node Group Configuration](#node-group-configuration)
7. [IRSA (IAM Roles for Service Accounts)](#irsa-iam-roles-for-service-accounts)
8. [Outputs & Access](#outputs--access)
9. [Deployment Guide](#deployment-guide)
10. [Troubleshooting](#troubleshooting)

---

## 🎯 **Overview**

This Terraform configuration provisions a production-ready AWS EKS (Elastic Kubernetes Service) cluster in the **ap-south-1 (Mumbai)** region with:

- ✅ **Multi-AZ deployment** (ap-south-1a, ap-south-1b) for high availability
- ✅ **Private node groups** in isolated subnets
- ✅ **Public load balancers** for external access
- ✅ **EBS CSI driver** for persistent storage
- ✅ **Metrics Server** for autoscaling (HPA)
- ✅ **Cluster Autoscaler** support (optional)
- ✅ **IRSA** for secure AWS service integration
- ✅ **Managed add-ons** for core functionality

**Provider Versions:**
- Terraform: >= 1.0
- AWS Provider: ~> 5.0
- Kubernetes Provider: ~> 2.0
- Helm Provider: ~> 2.0

**Region:** `ap-south-1` (Mumbai, India)

---

## 🌐 **Network Infrastructure**

### 1. `vpc.tf` - Virtual Private Cloud

**Purpose**: Creates an isolated network for the EKS cluster

**Configuration:**
```hcl
Resource: aws_vpc.aws-eks-vpc
CIDR Block: 10.0.0.0/16 (65,536 IP addresses)
```

**Key Features:**
- Dedicated VPC for EKS cluster isolation
- Tagged for Kubernetes cluster discovery
- Supports ~65K IP addresses (sufficient for large deployments)

**Tags:**
- `Name: aws-eks-vpc`
- `kubernetes.io/cluster/eks_cluster_ap_south_1: shared` (allows EKS to manage resources)

---

### 2. `subent.tf` - Subnet Configuration

**Purpose**: Creates public and private subnets across 2 availability zones

#### **Private Subnets** (for EKS nodes)

**private-ap-south-1a**
- CIDR: `10.0.0.0/19` (8,192 IPs)
- AZ: ap-south-1a
- Tag: `kubernetes.io/role/internal-elb: 1` (allows internal load balancers)

**private-ap-south-1b**
- CIDR: `10.0.32.0/19` (8,192 IPs)
- AZ: ap-south-1b
- Tag: `kubernetes.io/role/internal-elb: 1`

#### **Public Subnets** (for load balancers)

**public-ap-south-1a**
- CIDR: `10.0.64.0/19` (8,192 IPs)
- AZ: ap-south-1a
- Tag: `kubernetes.io/role/elb: 1` (allows public load balancers)
- Auto-assign public IPs: Enabled

**public-ap-south-1b**
- CIDR: `10.0.96.0/19` (8,192 IPs)
- AZ: ap-south-1b
- Tag: `kubernetes.io/role/elb: 1`
- Auto-assign public IPs: Enabled

**Why Multi-AZ?**
- High availability: If one AZ fails, workloads continue in other AZ
- Load distribution across availability zones
- Required for production EKS clusters

---

### 3. `internetgtway.tf` - Internet Gateway

**Purpose**: Provides internet connectivity for public subnets

**Configuration:**
```hcl
Resource: aws_internet_gateway.igw
Attached to: aws-eks-vpc
```

**Function:**
- Enables outbound internet access from public subnets
- Allows inbound traffic to public load balancers
- Required for kubectl access and external API calls

---

### 4. `natgtway.tf` - NAT Gateway

**Purpose**: Provides secure internet access for private subnets

**Configuration:**
```hcl
Resource: aws_nat_gateway.nat
Location: public-ap-south-1a
Elastic IP: Allocated automatically (aws_eip.nat)
```

**Function:**
- Allows private subnets (where EKS nodes live) to access the internet
- Hides internal IPs behind a single public IP
- Required for:
  - Pulling Docker images
  - AWS API calls (ECR, S3, CloudFront)
  - External database connections (MongoDB Atlas)
  - Package updates

**💡 Cost Optimization Note**: Using 1 NAT Gateway (instead of 2) saves ~$32/month. For production HA, consider deploying 2 NAT Gateways (one per AZ).

**📌 Important**: The NAT Gateway's Elastic IP must be whitelisted in MongoDB Atlas Network Access.

---

### 5. `routes.tf` - Route Tables

**Purpose**: Defines how traffic is routed within the VPC

#### **Private Route Table**

```hcl
Resource: aws_route_table.private
Associated with: private-ap-south-1a, private-ap-south-1b
```

**Route Configuration:**
- Destination: `0.0.0.0/0` (all internet traffic)
- Target: NAT Gateway

**Effect**: All outbound internet traffic from private subnets goes through NAT Gateway

#### **Public Route Table**

```hcl
Resource: aws_route_table.public
Associated with: public-ap-south-1a, public-ap-south-1b
```

**Route Configuration:**
- Destination: `0.0.0.0/0` (all internet traffic)
- Target: Internet Gateway

**Effect**: All traffic from public subnets goes directly to Internet Gateway

---

## ☸️ **EKS Cluster Configuration**

### 6. `eks.tf` - EKS Cluster

**Purpose**: Creates the managed Kubernetes control plane

**Configuration:**
```hcl
Resource: aws_eks_cluster.eks_cluster
Cluster Name: eks_cluster_ap_south_1
Role: eks-cluster-role-ap-south-1
Kubernetes Version: Latest (managed by AWS)
```

**VPC Configuration:**
- Subnets: All 4 subnets (2 private + 2 public)
- Why? Control plane can place ENIs in any AZ for HA

**IAM Role Attached:**
- Policy: `AmazonEKSClusterPolicy`
- Permissions: Manage EKS resources, EC2 instances, ENIs, security groups

**Key Features:**
- Managed control plane (AWS handles upgrades, patching)
- Multi-AZ control plane endpoints
- Encrypted etcd at rest
- Integrated with AWS CloudWatch for logs

**🔒 Security:**
- Private endpoint access: Enabled (secure internal communication)
- Public endpoint access: Enabled (for kubectl access)

---

### 7. `node.tf` - EKS Node Group

**Purpose**: Creates the worker nodes where pods run

**Configuration:**
```hcl
Resource: aws_eks_node_group.private-nodes
Node Group Name: private-nodes-ap-south-1
Subnets: private-ap-south-1a, private-ap-south-1b (private only)
```

**Instance Configuration:**
- **Instance Type**: `t3.medium` (2 vCPUs, 4GB RAM)
- **Capacity Type**: `ON_DEMAND` (always available, predictable pricing)
- **AMI**: Amazon EKS optimized Linux (managed by AWS)

**Scaling Configuration:**
```hcl
Desired Size: 2 nodes
Min Size: 2 nodes
Max Size: 5 nodes
```

**Update Configuration:**
- Max Unavailable: 1 (rolling updates, maintains 1 node during updates)

**Node Labels:**
- `role: general` (for workload scheduling)
- `Region: ap-south-1`

**Autoscaler Tags:**
- `k8s.io/cluster-autoscaler/enabled: true`
- `k8s.io/cluster-autoscaler/eks_cluster_ap_south_1: owned`

**IAM Policies Attached:**
- `AmazonEKSWorkerNodePolicy` (EKS node permissions)
- `AmazonEKS_CNI_Policy` (networking)
- `AmazonEC2ContainerRegistryReadOnly` (pull images from ECR)

**💰 Cost Estimate:**
- 2 x t3.medium ON_DEMAND: ~$60/month
- With 5 nodes (max scale): ~$150/month
- Plus EBS volumes (~$10-20/month)

**🎯 Why Private Subnets?**
- Enhanced security (no direct internet access)
- All outbound traffic goes through NAT Gateway
- Nodes get private IPs only

---

## 🔐 **IAM Roles & Permissions**

### 8. `iam-oidc.tf` - OIDC Provider

**Purpose**: Enables IRSA (IAM Roles for Service Accounts)

**Configuration:**
```hcl
Resource: aws_iam_openid_connect_provider.eks
Client ID: sts.amazonaws.com
Thumbprint: Auto-extracted from EKS cluster
```

**What is IRSA?**
- Maps Kubernetes ServiceAccounts to AWS IAM Roles
- No need to store AWS credentials in pods
- Each pod gets temporary credentials via STS

**How it works:**
1. Pod has a ServiceAccount with IAM role annotation
2. Kubernetes injects a signed JWT token into the pod
3. Pod exchanges JWT for temporary AWS credentials via STS
4. Pod can now access AWS services (S3, DynamoDB, etc.)

**🔒 Security Benefits:**
- No hardcoded AWS keys in ConfigMaps/Secrets
- Automatic credential rotation
- Fine-grained permissions per ServiceAccount

---

### 9. `iam-ebs-irsa.tf` - EBS CSI Driver IAM

**Purpose**: Grants EBS CSI driver permissions to manage EBS volumes

**Resources Created:**
1. **IAM Policy**: `AmazonEBSCSIDriverPolicy-ap-south-1`
2. **IAM Role**: `AmazonEKS_EBS_CSI_DriverRole-ap-south-1`
3. **Trust Policy**: Only `system:serviceaccount:kube-system:ebs-csi-controller-sa` can assume

**Permissions Granted:**
- `ec2:CreateVolume` - Create new EBS volumes
- `ec2:AttachVolume` - Attach volumes to EC2 instances
- `ec2:DeleteVolume` - Delete unused volumes
- `ec2:CreateSnapshot` - Backup volumes
- `ec2:DescribeVolumes` - List and query volumes
- `ec2:DescribeAvailabilityZones` - Place volumes in correct AZ

**Why needed?**
- PersistentVolumeClaims (PVCs) automatically create EBS volumes
- Without this role, PVCs stay in "Pending" state
- CSI driver needs AWS permissions to manage storage

**ServiceAccount:** `ebs-csi-controller-sa` in `kube-system` namespace

---

### 10. `iam-cluster-autoscaler.tf` - Cluster Autoscaler IAM

**Purpose**: Grants Cluster Autoscaler permissions to scale node groups

**Resources Created:**
1. **IAM Policy**: `AmazonEKSClusterAutoscalerPolicy-ap-south-1`
2. **IAM Role**: `AmazonEKSClusterAutoscalerRole-ap-south-1`
3. **Trust Policy**: Only `system:serviceaccount:kube-system:cluster-autoscaler` can assume

**Permissions Granted:**

**Read-Only Permissions:**
- `autoscaling:DescribeAutoScalingGroups` - Find node groups
- `autoscaling:DescribeAutoScalingInstances` - Get instance info
- `ec2:DescribeInstanceTypes` - Get instance specs (CPU, RAM)

**Write Permissions:**
- `autoscaling:SetDesiredCapacity` - Scale nodes (e.g., 2 → 4)
- `autoscaling:TerminateInstanceInAutoScalingGroup` - Remove nodes
- `eks:DescribeNodegroup` - Get node group details

**How it works:**
1. Pods are pending due to insufficient resources
2. Cluster Autoscaler detects pending pods
3. Calls `SetDesiredCapacity` to increase node count
4. New nodes join cluster, pods get scheduled

**📝 Note**: This is configured but optional. HPA (Horizontal Pod Autoscaler) handles pod scaling without node scaling.

---

### 11. `iam-test.tf` - Test OIDC Role

**Purpose**: Example/test IAM role for IRSA validation

**Configuration:**
```hcl
IAM Role: test-oidc-ap-south-1
ServiceAccount: aws-test in default namespace
Permissions: S3 ListBuckets (read-only)
```

**Use Case:**
- Verify IRSA is working correctly
- Template for creating additional IAM roles for pods
- Can be removed in production

**Test Command:**
```bash
kubectl run aws-test --image=amazon/aws-cli --serviceaccount=aws-test -- s3 ls
```

---

### 12. `aws-auth.tf` - Cluster Access ConfigMap

**Purpose**: Maps AWS IAM identities to Kubernetes RBAC

**Configuration:**
```hcl
Resource: kubernetes_config_map.aws_auth
Namespace: kube-system
```

**MapRoles (IAM Roles → K8s Groups):**
- Node IAM Role → `system:nodes` group
  - Allows EC2 instances to join cluster as nodes

**MapUsers (IAM Users → K8s Users):**
- IAM User: `arn:aws:iam::YOUR_AWS_ACCOUNT_ID:user/devops-user`
- K8s Username: `devops-user`
- K8s Groups: `system:masters` (full admin access)

**How to add more users:**
```yaml
mapUsers:
  - userarn: "arn:aws:iam::123456789012:user/jane"
    username: "jane"
    groups:
      - "system:masters"
```

**⚠️ Important**: Incorrect configuration can lock you out of the cluster!

---

## 🔌 **EKS Add-ons**

### 13. `addons.tf` - Managed EKS Add-ons

**Purpose**: Installs essential Kubernetes components managed by AWS

#### **1. CoreDNS**
```hcl
Addon Name: coredns
Purpose: DNS resolution for services and pods
```
- Resolves `service-name.namespace.svc.cluster.local` to ClusterIP
- Required for inter-pod communication

#### **2. kube-proxy**
```hcl
Addon Name: kube-proxy
Purpose: Network proxy on each node
```
- Implements Kubernetes Service abstraction
- Routes traffic to correct pods via iptables/IPVS

#### **3. vpc-cni**
```hcl
Addon Name: vpc-cni
Purpose: AWS VPC networking for pods
```
- Assigns VPC IP addresses to pods
- Enables pods to communicate with AWS services
- Uses secondary ENIs on EC2 instances

#### **4. aws-ebs-csi-driver**
```hcl
Addon Name: aws-ebs-csi-driver
Version: Latest
Service Account Role: AmazonEKS_EBS_CSI_DriverRole-ap-south-1
```
- Manages EBS volumes for PersistentVolumes
- Supports dynamic provisioning (gp2, gp3, io1, io2)
- Required for stateful applications

#### **5. metrics-server**
```hcl
Addon Name: metrics-server
Version: v0.8.0-eksbuild.1
Purpose: Resource metrics for autoscaling
```
- Collects CPU/memory metrics from kubelet
- Required for HPA (Horizontal Pod Autoscaler)
- Provides `kubectl top nodes` and `kubectl top pods`

**🔧 Add-on Management:**
- AWS manages upgrades and compatibility
- `resolve_conflicts_on_create: OVERWRITE` ensures clean installation
- Automatically updated with EKS version upgrades

---

## 📊 **Outputs & Access**

### 14. `output.tf` - Terraform Outputs

**Purpose**: Exports important values after infrastructure creation

#### **EKS Cluster Outputs**
- `eks_cluster_name` - Name of the cluster
- `eks_cluster_endpoint` - API server endpoint (for kubectl)
- `eks_cluster_version` - Kubernetes version
- `eks_cluster_arn` - Cluster ARN (for IAM policies)
- `eks_cluster_certificate_authority_data` - CA cert (base64)

#### **Network Outputs**
- `vpc_id` - VPC ID
- `vpc_cidr_block` - 10.0.0.0/16
- `private_subnet_ids` - Private subnet IDs (for RDS, etc.)
- `public_subnet_ids` - Public subnet IDs (for load balancers)

#### **IAM Outputs**
- `eks_cluster_role_arn` - Cluster IAM role
- `eks_node_group_role_arn` - Node IAM role
- `cluster_autoscaler_role_arn` - Autoscaler IAM role (for ServiceAccount)
- `oidc_provider_arn` - OIDC provider ARN (for IRSA)

#### **Node Group Outputs**
- `node_group_name` - Node group name
- `node_group_status` - Current status (ACTIVE, CREATING, etc.)
- `node_group_instance_types` - [t3.medium]
- `node_group_scaling_config` - Min: 2, Max: 5, Desired: 2

#### **Quick Access Command**
```bash
kubectl_config_command = "aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1"
```

**View Outputs:**
```bash
terraform output
terraform output eks_cluster_endpoint
terraform output -json > outputs.json
```

---

## 🚀 **Deployment Guide**

### Prerequisites

1. **AWS CLI Configured**
```bash
aws configure
# Enter: Access Key ID, Secret Access Key, Region (ap-south-1)
```

2. **Terraform Installed**
```bash
terraform --version
# Should be >= 1.0
```

3. **kubectl Installed**
```bash
kubectl version --client
```

4. **IAM Permissions Required**
- EC2 (VPC, Subnets, Security Groups, NAT Gateway)
- EKS (Cluster, Node Groups, Add-ons)
- IAM (Roles, Policies, OIDC Provider)
- CloudWatch Logs

---

### Step-by-Step Deployment

#### **Step 1: Initialize Terraform**
```bash
cd ./terraform-India

terraform init
```
**What it does:**
- Downloads AWS provider plugins
- Initializes backend (local state file)
- Validates configuration syntax

**Expected Output:**
```
Terraform has been successfully initialized!
```

---

#### **Step 2: Validate Configuration**
```bash
terraform validate
```
**Checks:**
- Syntax errors
- Missing required arguments
- Invalid resource references

---

#### **Step 3: Plan Infrastructure**
```bash
terraform plan -out=tfplan
```
**What it does:**
- Shows what will be created/modified/destroyed
- Detects configuration drift
- Saves plan to file

**Review Output:**
- Resources to add: ~40-50 resources
- No resources to destroy (if first deployment)
- Check estimated costs

**⏱️ Estimated Time**: 2-3 minutes

---

#### **Step 4: Apply Infrastructure**
```bash
terraform apply tfplan
```
**What it creates:**
1. VPC, Subnets, Internet Gateway (1-2 min)
2. NAT Gateway, Route Tables (2-3 min)
3. IAM Roles, Policies, OIDC Provider (1 min)
4. EKS Cluster (10-12 min) ⏰
5. Node Group (5-7 min)
6. EKS Add-ons (2-3 min)

**⏱️ Total Time**: ~20-25 minutes

**Expected Output:**
```
Apply complete! Resources: 45 added, 0 changed, 0 destroyed.

Outputs:
eks_cluster_name = "eks_cluster_ap_south_1"
eks_cluster_endpoint = "https://ABC123.gr7.ap-south-1.eks.amazonaws.com"
kubectl_config_command = "aws eks update-kubeconfig ..."
```

---

#### **Step 5: Configure kubectl**
```bash
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1
```
**What it does:**
- Updates `~/.kube/config` with cluster credentials
- Sets current context to new cluster

**Verify Access:**
```bash
kubectl get nodes
```
**Expected Output:**
```
NAME                                           STATUS   ROLES    AGE   VERSION
ip-10-0-1-123.ap-south-1.compute.internal     Ready    <none>   5m    v1.28.x
ip-10-0-33-456.ap-south-1.compute.internal    Ready    <none>   5m    v1.28.x
```

---

#### **Step 6: Verify Add-ons**
```bash
kubectl get pods -n kube-system
```
**Should see:**
- `coredns-xxx` (2 replicas)
- `ebs-csi-controller-xxx` (2 replicas)
- `ebs-csi-node-xxx` (1 per node)
- `kube-proxy-xxx` (1 per node)
- `aws-node-xxx` (VPC CNI, 1 per node)
- `metrics-server-xxx` (1 replica)

---

#### **Step 7: Test Storage**
```bash
# Create test PVC
kubectl apply -f ./k8s/test-pvc.yaml

# Verify EBS volume is created
kubectl get pvc -n game-app
```
**Expected:**
```
NAME       STATUS   VOLUME     CAPACITY   STORAGECLASS
test-pvc   Bound    pvc-xxx    1Gi        gp2
```

---

### Updating Infrastructure

**Modify Terraform files → Plan → Apply**
```bash
# Make changes to .tf files
terraform plan -out=tfplan
terraform apply tfplan
```

**⚠️ Caution**: Some changes force resource recreation (e.g., changing VPC CIDR)

---

### Destroying Infrastructure

**When to destroy:**
- Development/testing cleanup
- Migrating to new region
- Complete rebuild needed

**Commands:**
```bash
# Preview what will be destroyed
terraform plan -destroy

# Destroy infrastructure
terraform destroy

# Auto-approve (skip confirmation)
terraform destroy -auto-approve
```

**⏱️ Destruction Time**: ~15-20 minutes

**📝 Order of Destruction:**
1. EKS Add-ons
2. Node Group
3. EKS Cluster
4. NAT Gateway
5. Internet Gateway
6. Subnets, Route Tables
7. VPC
8. IAM Roles, Policies

**⚠️ Warning**: This is irreversible! All data in EBS volumes will be lost.

---

## 🔧 **Variables Configuration**

### 15. `variables.tf` - Input Variables

**Purpose**: Parameterize configuration for reusability

**Defined Variables:**

#### `cluster_name`
- **Description**: Name of the EKS cluster
- **Type**: string
- **Default**: `eks_cluster_ap_south_1`
- **Override**: `terraform apply -var="cluster_name=my-cluster"`

#### `region`
- **Description**: AWS region for deployment
- **Type**: string
- **Default**: `ap-south-1`
- **Override**: `terraform apply -var="region=us-east-1"`

**Using Variables File:**
```hcl
# terraform.tfvars
cluster_name = "prod-eks-cluster"
region       = "ap-south-1"
```

---

## 📁 **File Summary**

| File | Purpose | Resources | Lines |
|------|---------|-----------|-------|
| `provider.tf` | Provider configuration | 3 providers | 31 |
| `vpc.tf` | VPC creation | 1 VPC | 8 |
| `subent.tf` | Subnet configuration | 4 subnets | 49 |
| `internetgtway.tf` | Internet Gateway | 1 IGW | 7 |
| `natgtway.tf` | NAT Gateway + EIP | 2 resources | 19 |
| `routes.tf` | Route tables | 2 tables + 4 associations | 47 |
| `eks.tf` | EKS cluster | 1 cluster + IAM role | 49 |
| `node.tf` | Node group | 1 node group + IAM role | 76 |
| `addons.tf` | EKS add-ons | 5 add-ons | 40 |
| `iam-oidc.tf` | OIDC provider | 1 OIDC provider | 10 |
| `iam-ebs-irsa.tf` | EBS CSI IAM | 1 role + 1 policy | 58 |
| `iam-cluster-autoscaler.tf` | Autoscaler IAM | 1 role + 1 policy | 111 |
| `iam-test.tf` | Test OIDC role | 1 role + 1 policy | 45 |
| `aws-auth.tf` | Cluster access | 1 ConfigMap | 27 |
| `output.tf` | Output values | 20+ outputs | 152 |
| `variables.tf` | Input variables | 2 variables | 11 |

**Total**: 16 Terraform files, ~540 lines of infrastructure code

---

## ⚠️ **Troubleshooting**

### Issue 1: Terraform Init Fails
**Error**: `Failed to download provider plugins`

**Fix:**
```bash
# Clear cache
rm -rf .terraform .terraform.lock.hcl

# Re-initialize
terraform init
```

---

### Issue 2: kubectl Cannot Connect
**Error**: `The connection to the server was refused`

**Fix:**
```bash
# Reconfigure kubectl
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1

# Verify AWS credentials
aws sts get-caller-identity
```

---

### Issue 3: PVC Stays Pending
**Error**: `ProvisioningFailed: Failed to provision volume`

**Possible Causes:**
1. EBS CSI driver not installed
2. IAM role not configured
3. No available storage in AZ

**Fix:**
```bash
# Check EBS CSI driver
kubectl get pods -n kube-system | grep ebs-csi

# Check IAM role
kubectl describe sa ebs-csi-controller-sa -n kube-system

# Verify storage class
kubectl get sc
```

---

### Issue 4: Nodes Not Joining Cluster
**Error**: Nodes show in AWS but not in `kubectl get nodes`

**Possible Causes:**
1. aws-auth ConfigMap incorrect
2. Security group blocking traffic
3. Node IAM role missing permissions

**Fix:**
```bash
# Check aws-auth
kubectl get configmap aws-auth -n kube-system -o yaml

# Check node group status
aws eks describe-nodegroup --cluster-name eks_cluster_ap_south_1 --nodegroup-name private-nodes-ap-south-1 --region ap-south-1
```

---

### Issue 5: Terraform State Locked
**Error**: `Error acquiring the state lock`

**Cause**: Previous terraform command interrupted

**Fix:**
```bash
# Force unlock (use ID from error message)
terraform force-unlock <LOCK_ID>
```

---

### Issue 6: NAT Gateway Expensive
**Issue**: NAT Gateway costs ~$32/month

**Options:**
1. **Use NAT Instance** (cheaper but requires management)
2. **Use PrivateLink** (for specific AWS services)
3. **Accept cost** (simplest, most reliable)

**Current Setup**: 1 NAT Gateway (cost-optimized, single point of failure)

---

## 💰 **Cost Breakdown**

### Monthly Costs (Estimate)

| Resource | Quantity | Unit Cost | Monthly Cost |
|----------|----------|-----------|--------------|
| **EKS Cluster** | 1 | $73 | $73 |
| **t3.medium Nodes** | 2 | $30 | $60 |
| **NAT Gateway** | 1 | $32 | $32 |
| **NAT Data Transfer** | ~100GB | $0.045/GB | $4.50 |
| **EBS Volumes (gp2)** | ~50GB | $0.10/GB | $5 |
| **Load Balancer (NLB)** | 1 | $16 | $16 |
| **Data Transfer (out)** | ~50GB | $0.09/GB | $4.50 |

**Total Estimated Cost**: **~$195/month**

**Cost at Max Scale (5 nodes)**: **~$290/month**

### Cost Optimization Tips

1. **Use Spot Instances** (save 70% on compute)
   - Change `capacity_type = "SPOT"`
   - Risk: Nodes can be terminated with 2-minute notice

2. **Use Fargate for Burst Workloads**
   - Pay only when pods run
   - No node management overhead

3. **Use gp3 instead of gp2**
   - 20% cheaper than gp2
   - Better performance baseline

4. **Schedule Dev/Test Clusters**
   - Stop nodes during off-hours
   - Save ~50% on non-production

5. **Reserved Instances**
   - 1-year commitment: 40% savings
   - 3-year commitment: 60% savings

---

---

## 📚 **Additional Resources**

- **AWS EKS Best Practices**: https://aws.github.io/aws-eks-best-practices/
- **Terraform AWS Provider**: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
- **EKS Workshop**: https://www.eksworkshop.com/
- **Kubernetes Documentation**: https://kubernetes.io/docs/

---

## 📝 **Summary**

This Terraform configuration provides:
- ✅ Production-ready EKS cluster in Mumbai (ap-south-1)
- ✅ Multi-AZ deployment for high availability
- ✅ Private node groups for security
- ✅ Managed add-ons for core functionality
- ✅ IRSA for secure AWS service integration
- ✅ Autoscaling support (HPA + optional Cluster Autoscaler)
- ✅ EBS CSI driver for persistent storage
- ✅ Complete IAM roles and policies
- ✅ Comprehensive outputs for easy access

**Infrastructure Components**: 45+ AWS resources  
**Estimated Monthly Cost**: $195 (baseline), $290 (max scale)  
**Deployment Time**: 20-25 minutes  
**High Availability**: Multi-AZ across ap-south-1a and ap-south-1b

---

**Document Created**: November 4, 2025  
**Last Updated**: November 4, 2025  
**Version**: 1.0  
**Region**: ap-south-1 (Mumbai, India)  
**Maintained By**: DevOps Team

---

