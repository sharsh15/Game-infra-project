# 🚀 Game Backend Deployment Flow Guide

## 📋 Overview
This guide walks you through deploying the complete game backend infrastructure on AWS EKS with monitoring and auto-scaling.

---

## 🎯 Phase 1: Infrastructure Setup (Terraform)

### Option A: Single Region Deployment

**Choose one region and deploy:**

```bash
# India Region (ap-south-1)
cd terraform-India
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# OR Frankfurt Region (eu-central-1)  
cd terraform-Frankfurt
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# OR N.Virginia Region (us-east-1)
cd terraform-N.Virginia
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# OR Seoul Region (ap-northeast-2)
cd terraform-Seoul
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### Option B: Multi-Region with Global Accelerator

**Deploy in this order:**

```bash
# 1. Deploy Global Accelerator
cd terraform-global
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# 2. Deploy Primary Region (India)
cd ../terraform-India
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# 3. Deploy Secondary Region (Frankfurt)
cd ../terraform-Frankfurt
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# 4. Deploy Tertiary Region (N.Virginia)
cd ../terraform-N.Virginia
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# 5. Deploy Fourth Region (Seoul)
cd ../terraform-Seoul
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### Configure kubectl Access

**For single region:**
```bash
# Replace region with your chosen region
aws eks update-kubeconfig --region ap-south-1 --name game-backend-cluster
```

**For multi-region:**
```bash
# Configure access to all regions
aws eks update-kubeconfig --region ap-south-1 --name game-backend-cluster --alias india
aws eks update-kubeconfig --region eu-central-1 --name game-backend-cluster --alias frankfurt  
aws eks update-kubeconfig --region us-east-1 --name game-backend-cluster --alias virginia
aws eks update-kubeconfig --region ap-northeast-2 --name game-backend-cluster --alias seoul
```

---

## 🔧 Phase 2: Kubernetes Monitoring Setup

### Step 1: Install Prometheus Stack

```bash
cd k8s

# Add Helm repository
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus + Grafana
helm install prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace \
  --values prometheus-stack-values.yaml \
  --wait
```

**Wait for monitoring to be ready:**
```bash
# Check status
kubectl get pods -n monitoring

# All pods should be Running/Completed
```

---

## 📦 Phase 3: Application Deployment

### Step 1: Prepare Environment

**Set required environment variables:**
```bash
# Set your SMTP password for email functionality
export SMTP_PASSWORD="your-smtp-password-here"

# Verify it's set
echo $SMTP_PASSWORD
```

### Step 2: Deploy Backend Application

**Option A: Automated Deployment (Recommended)**
```bash
cd k8s
bash deployment.sh
```

**Option B: Manual Step-by-Step Deployment**

```bash
# 1. Create namespace and basic resources
kubectl apply -f namespace.yml
kubectl apply -f serviceaccount-ebs.yaml
kubectl apply -f ebs-csi-controller-sa.yaml
kubectl apply -f uploads-pvc.yaml
kubectl apply -f configmap.yaml

# 2. Configure secrets (UPDATE THESE WITH YOUR ACTUAL VALUES FIRST!)
kubectl apply -f dockerhub-secret.yaml
kubectl apply -f backend-secret.yaml
kubectl apply -f aws-creds.yaml
kubectl apply -f smtp-secret.yaml

# 3. Deploy databases
kubectl apply -f mongodb-service.yaml
kubectl apply -f mongodb-statefulset.yaml
kubectl apply -f redis-service.yaml
kubectl apply -f redis-statefulset.yaml

# 4. Wait for databases to be ready
kubectl wait --for=condition=ready pod -l app=mongodb -n game-app --timeout=300s
kubectl wait --for=condition=ready pod -l app=redis -n game-app --timeout=300s

# 5. Deploy game backend
kubectl apply -f game-backend-deployment.yaml
kubectl apply -f game-backend-service.yaml

# 6. Wait for backend to be ready
kubectl wait --for=condition=ready pod -l app=game-backend -n game-app --timeout=300s

# 7. Configure auto-scaling
kubectl apply -f hpa.yaml
```

---

## 📊 Phase 4: Monitoring Configuration

### Step 1: Configure Prometheus Scraping

```bash
# Apply service monitor for metrics collection
kubectl apply -f game-backend-servicemonitor.yaml

# Apply Prometheus selector patch to enable ServiceMonitor discovery
kubectl apply -f prometheus-selector-patch.yaml

# Verify the patch was applied
kubectl get prometheus prometheus-stack-kube-prom-prometheus -n monitoring -o yaml | grep -A 5 serviceMonitorSelector
```

### Step 2: Import Grafana Dashboard

```bash
# Wait for Grafana to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=grafana -n monitoring --timeout=300s

# Import the dashboard
bash import-dashboard.sh
```

---

## ✅ Phase 5: Verification & Testing

### Step 1: Check Application Health

```bash
# Check all resources in game-app namespace
kubectl get all -n game-app

# Check HPA status
kubectl get hpa -n game-app

# Check pod logs
kubectl logs -f deployment/game-backend -n game-app --tail=50
```

### Step 2: Test API Endpoints

```bash
# Get LoadBalancer URL
kubectl get svc game-backend -n game-app

# Test health endpoint (replace with your LoadBalancer URL)
curl https://your-loadbalancer-url/api/health

# Test metrics endpoint
curl https://your-loadbalancer-url/metrics
```

### Step 3: Access Monitoring

```bash
# Get Grafana admin password
kubectl get secret prometheus-stack-grafana -n monitoring -o jsonpath="{.data.admin-password}" | base64 --decode ; echo

# Port forward to access Grafana
kubectl port-forward svc/prometheus-stack-grafana 3000:80 -n monitoring

# Access Grafana at: http://localhost:3000
# Username: admin
# Password: (from command above)
```

---

## 🔄 Phase 6: Multi-Region Setup (If Applicable)

**If you deployed multiple regions, repeat Phase 2-5 for each region:**

```bash
# Switch to different region
kubectl config use-context frankfurt  # or virginia, seoul

# Repeat Phase 2-5 for this region
# ... (same steps as above)
```

---

## 📋 Deployment Checklist

### ✅ Infrastructure
- [ ] Terraform applied successfully
- [ ] EKS cluster(s) running
- [ ] kubectl configured for all regions
- [ ] Node groups healthy

### ✅ Monitoring
- [ ] Prometheus Stack installed
- [ ] All monitoring pods running
- [ ] Grafana accessible
- [ ] ServiceMonitor applied
- [ ] Prometheus selector patch applied
- [ ] Prometheus discovering game-backend metrics

### ✅ Application
- [ ] Namespace created (`game-app`)
- [ ] All secrets applied and valid
- [ ] ConfigMap applied
- [ ] PVC created
- [ ] MongoDB running (1 pod)
- [ ] Redis running (1 pod)
- [ ] Game Backend running (2+ pods)
- [ ] LoadBalancer service active
- [ ] HPA configured and monitoring

### ✅ Verification
- [ ] Health endpoint returns 200
- [ ] Metrics endpoint accessible
- [ ] Grafana dashboard showing data
- [ ] Auto-scaling working
- [ ] Logs are clean

---

## 🚨 Troubleshooting

### Common Issues

**Pods not starting:**
```bash
kubectl describe pods -n game-app
kubectl logs deployment/game-backend -n game-app
```

**LoadBalancer pending:**
```bash
kubectl describe svc game-backend -n game-app
# Check AWS Load Balancer Controller is installed
```

**Grafana dashboard no data:**
```bash
# Check ServiceMonitor exists
kubectl get servicemonitor -n monitoring

# Verify Prometheus selector patch is applied
kubectl get prometheus prometheus-stack-kube-prom-prometheus -n monitoring -o yaml | grep -A 5 serviceMonitorSelector

# Check Prometheus logs
kubectl logs prometheus-stack-kube-prom-prometheus-0 -n monitoring

# Check if targets are discovered
kubectl port-forward svc/prometheus-stack-kube-prom-prometheus 9090:9090 -n monitoring
# Then visit http://localhost:9090/targets to see if game-backend is listed
```

**HPA not scaling:**
```bash
kubectl describe hpa game-backend-hpa -n game-app
kubectl top pods -n game-app
```

---

## 🎯 Expected Results

After successful deployment you should have:

1. **Infrastructure**: EKS cluster(s) with auto-scaling node groups
2. **Application**: Game backend running with 2+ pods, auto-scaling 2-15 pods
3. **Databases**: MongoDB and Redis running with persistent storage
4. **Monitoring**: Prometheus collecting metrics, Grafana showing comprehensive dashboard
5. **Networking**: LoadBalancer exposing backend, Global Accelerator (if multi-region)
6. **Security**: All secrets properly configured, RBAC applied

### Access Points

- **API**: `https://your-loadbalancer-url/api/health`
- **Metrics**: `https://your-loadbalancer-url/metrics`
- **Grafana**: `http://localhost:3000` (port-forwarded)
- **Prometheus**: `http://localhost:9090` (port-forwarded)

---

## 📝 Important Notes

1. **Update Secrets**: Modify `backend-secret.yaml` with your actual credentials before deployment
2. **SMTP Configuration**: Set `SMTP_PASSWORD` environment variable for email functionality
3. **Docker Hub**: Ensure `dockerhub-secret.yaml` has valid credentials for private repository
4. **Monitoring Delay**: Dashboard data appears 2-3 minutes after ServiceMonitor application
5. **Resource Limits**: Current setup uses 1Gi memory, 500m CPU per pod - adjust based on needs
6. **Persistence**: MongoDB and Redis data persists across pod restarts
7. **Scaling**: HPA monitors CPU/Memory usage and scales automatically

This deployment flow gives you a **production-ready, auto-scaling, monitored game backend** on AWS EKS! 🚀 