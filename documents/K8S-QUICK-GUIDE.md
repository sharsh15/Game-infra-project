# ☸️ Kubernetes Quick Guide - Game Backend

**Quick reference for Kubernetes configurations and deployment**

---

## 📋 What's Deployed

### Application Stack
- **Game Backend**: Node.js application (2-15 pods with HPA)
- **Redis**: Caching layer (1 pod, StatefulSet)
- **MongoDB**: MongoDB Atlas (cloud-managed)
- **Load Balancer**: AWS Network Load Balancer (public)
- **Storage**: AWS EBS volumes (persistent)

### Kubernetes Resources
- **Namespace**: `game-app`
- **Deployments**: 1 (game-backend)
- **StatefulSets**: 1 (redis)
- **Services**: 2 (game-backend LoadBalancer, redis ClusterIP)
- **HPA**: 1 (auto-scaling 2-15 pods)
- **Secrets**: 4 (backend, docker, smtp, aws)
- **ConfigMaps**: 1 (app config)
- **PVC**: 1 (uploads storage, 5Gi)

---

## 🚀 Quick Deployment

### Option 1: Automated Script (Recommended)
```bash
cd ./k8s

# Set SMTP password
export SMTP_PASSWORD="your-gmail-app-password"

# Run deployment script
./deployment.sh

# Verify deployment
kubectl get all -n game-app
```

### Option 2: Manual Deployment
```bash
cd ./k8s

# 1. Core Infrastructure
kubectl apply -f namespace.yml
kubectl apply -f serviceaccount-ebs.yaml
kubectl apply -f uploads-pvc.yaml

# 2. Configuration
kubectl apply -f configmap.yaml

# 3. Secrets
kubectl apply -f dockerhub-secret.yaml
kubectl apply -f smtp-secret.yaml
kubectl apply -f backend-secret.yaml
kubectl apply -f aws-creds.yaml

# 4. Redis
kubectl apply -f redis-service.yaml
kubectl apply -f redis-statefulset.yaml

# 5. Application
kubectl apply -f game-backend-deployment.yaml
kubectl apply -f game-backend-service.yaml

# 6. Wait for deployment
kubectl rollout status deployment/game-backend -n game-app

# 7. Autoscaling
kubectl apply -f hpa.yaml

# 8. Verify
kubectl get all -n game-app
```

---

## 📁 File Overview

### Core Files

| File | Type | Purpose |
|------|------|---------|
| `namespace.yml` | Namespace | Creates `game-app` namespace |
| `configmap.yaml` | ConfigMap | Non-sensitive app config |
| `game-backend-deployment.yaml` | Deployment | Main application (Node.js) |
| `game-backend-service.yaml` | Service | LoadBalancer (public access) |
| `hpa.yaml` | HPA | Auto-scaling (2-15 pods) |

### Storage

| File | Type | Purpose |
|------|------|---------|
| `uploads-pvc.yaml` | PVC | 5Gi EBS for uploads |
| `serviceaccount-ebs.yaml` | ServiceAccount | EBS CSI driver SA |
| `ebs-csi-controller-sa.yaml` | ServiceAccount | EBS controller SA |

### Secrets

| File | Type | Purpose |
|------|------|---------|
| `backend-secret.yaml` | Secret | MongoDB, Redis, Firebase, CloudFront |
| `dockerhub-secret.yaml` | Secret | Docker Hub credentials |
| `smtp-secret.yaml` | Secret | Gmail SMTP password |
| `aws-creds.yaml` | Secret | AWS GameLift credentials |

### Data Services

| File | Type | Purpose |
|------|------|---------|
| `redis-statefulset.yaml` | StatefulSet | Redis cache (1 pod) |
| `redis-service.yaml` | Service | Redis ClusterIP |
| `mongodb-statefulset.yaml` | StatefulSet | MongoDB (not used - using Atlas) |
| `mongodb-service.yaml` | Service | MongoDB (not used) |

### Cluster Autoscaler (Optional)

| File | Type | Purpose |
|------|------|---------|
| `cluster-autoscaler-serviceaccount.yaml` | ServiceAccount | IRSA for autoscaler |
| `cluster-autoscaler-rbac.yaml` | RBAC | Kubernetes permissions |
| `cluster-autoscaler-deployment.yaml` | Deployment | Node autoscaler |

### Monitoring (Optional)

| File | Type | Purpose |
|------|------|---------|
| `game-backend-servicemonitor.yaml` | ServiceMonitor | Prometheus metrics |
| `prometheus-stack-values.yaml` | Helm Values | Prometheus stack config |
| `prometheus-selector-patch.yaml` | Patch | Prometheus selector fix |

### Utilities

| File | Type | Purpose |
|------|------|---------|
| `deployment.sh` | Script | Automated deployment |
| `import-dashboard.sh` | Script | Import Grafana dashboards |
| `test-pod.yaml` | Pod | Test storage |
| `test-pvc.yaml` | PVC | Test EBS provisioning |
| `aws-auth-configmap.yaml` | ConfigMap | EKS cluster access |
| `cluster-config.yml` | Kind Config | Local testing |

**Total**: 25 files

---

## ⚙️ Configuration Summary

### Game Backend Deployment
- **Image**: `projectx2025/game-backend:v13-test`
- **Port**: 5000
- **Resources**: 
  - Requests: 250m CPU, 512Mi RAM
  - Limits: 500m CPU, 1Gi RAM
- **Health Checks**: Startup, liveness, readiness probes on `/api/health`
- **Volume**: Uploads mounted at `/usr/src/app/uploads`

### HPA (Horizontal Pod Autoscaler)
- **Min Pods**: 2
- **Max Pods**: 15
- **Scale Up**: When CPU > 60% or Memory > 70%
- **Scale Down**: After 5 minutes below threshold
- **Behavior**: Aggressive scale-up, conservative scale-down

### Redis
- **Image**: `redis:7.0-alpine`
- **Storage**: 5Gi persistent volume
- **Port**: 6379
- **Authentication**: Password protected
- **Persistence**: AOF enabled

### Load Balancer
- **Type**: Network Load Balancer (AWS NLB)
- **Scheme**: Internet-facing (public)
- **Port**: 80 (external) → 5000 (container)
- **Health Check**: `/api/health`

---

## 🔍 Common Operations

### Check Deployment Status
```bash
# All resources
kubectl get all -n game-app

# Pods
kubectl get pods -n game-app

# Services
kubectl get svc -n game-app

# HPA
kubectl get hpa -n game-app

# PVC
kubectl get pvc -n game-app
```

### View Logs
```bash
# All pods
kubectl logs -f deployment/game-backend -n game-app

# Specific pod
kubectl logs -f <pod-name> -n game-app

# Previous crashed pod
kubectl logs <pod-name> -n game-app --previous
```

### Update Application
```bash
# Update image version
kubectl set image deployment/game-backend \
  game-backend=projectx2025/game-backend:v14 -n game-app

# Watch rollout
kubectl rollout status deployment/game-backend -n game-app

# Rollback if needed
kubectl rollout undo deployment/game-backend -n game-app
```

### Scale Manually
```bash
# Override HPA temporarily
kubectl scale deployment game-backend --replicas=5 -n game-app

# Re-enable HPA
kubectl apply -f hpa.yaml
```

### Debug Pod
```bash
# Describe pod
kubectl describe pod <pod-name> -n game-app

# Shell into pod
kubectl exec -it <pod-name> -n game-app -- /bin/bash

# Check metrics
kubectl top pods -n game-app
kubectl top nodes
```

### Restart Deployment
```bash
kubectl rollout restart deployment/game-backend -n game-app
```

### Delete and Redeploy
```bash
kubectl delete -f game-backend-deployment.yaml
kubectl apply -f game-backend-deployment.yaml
```

---

## 🔧 Troubleshooting

### Issue: ImagePullBackOff
**Cause**: Docker Hub authentication failed

**Fix**:
```bash
kubectl get secret dockerhub-secret -n game-app
kubectl apply -f dockerhub-secret.yaml
```

### Issue: CrashLoopBackOff
**Cause**: Application startup failure

**Fix**:
```bash
kubectl logs <pod-name> -n game-app
kubectl describe pod <pod-name> -n game-app
# Check for missing env vars or MongoDB connection
```

### Issue: PVC Pending
**Cause**: EBS CSI driver not configured

**Fix**:
```bash
kubectl get pods -n kube-system | grep ebs-csi
kubectl apply -f ebs-csi-controller-sa.yaml
```

### Issue: HPA Not Scaling
**Cause**: Metrics server not installed

**Fix**:
```bash
kubectl get deployment metrics-server -n kube-system
kubectl top pods -n game-app  # Should show metrics
```

### Issue: Pods Pending
**Cause**: Insufficient resources

**Fix**:
```bash
kubectl describe pod <pod-name> -n game-app
# Check events for scheduling issues
# May need to scale nodes or adjust resource requests
```

### Issue: Service No External IP
**Cause**: LoadBalancer provisioning

**Fix**:
```bash
kubectl get svc game-backend -n game-app
# Wait 2-3 minutes for AWS NLB provisioning
# Check AWS Console → EC2 → Load Balancers
```

### Issue: MongoDB Connection Failed
**Cause**: IP not whitelisted in MongoDB Atlas

**Fix**:
1. Get NAT Gateway public IP from AWS Console
2. Add to MongoDB Atlas → Network Access
3. Or use `0.0.0.0/0` for development

### Issue: Health Check Failing
**Cause**: App not ready or wrong health endpoint

**Fix**:
```bash
kubectl logs <pod-name> -n game-app
# Test health endpoint manually
kubectl exec -it <pod-name> -n game-app -- curl localhost:5000/api/health
```

---

## 📈 Monitoring

### Check HPA Status
```bash
# Watch HPA
kubectl get hpa game-backend-hpa -n game-app -w

# Describe HPA
kubectl describe hpa game-backend-hpa -n game-app

# Check metrics
kubectl top pods -n game-app -l app=game-backend
```

### Check Cluster Autoscaler
```bash
# Autoscaler logs
kubectl logs -n kube-system -l app=cluster-autoscaler -f

# Node count
kubectl get nodes

# Pending pods
kubectl get pods -A --field-selector=status.phase=Pending
```

### Check Resource Usage
```bash
# Node resources
kubectl top nodes

# Pod resources
kubectl top pods -n game-app

# Describe nodes for capacity
kubectl describe nodes
```

---

## 🔒 Security Best Practices

1. **Secrets**: Never commit to Git, use AWS Secrets Manager in production
2. **RBAC**: Use least privilege, create service accounts
3. **Network Policies**: Restrict pod-to-pod communication
4. **Resource Limits**: Always set requests and limits
5. **Image Security**: Use specific tags, scan for vulnerabilities
6. **IRSA**: Use IAM roles for AWS service access (no hardcoded keys)

---

## 📊 Key Metrics to Monitor

### Application Metrics
- Request rate and response time
- Error rate (4xx, 5xx)
- Active connections
- Database query latency

### Infrastructure Metrics
- Pod CPU and memory usage
- Node CPU and memory usage
- HPA current/desired replicas
- Pod restart count
- PVC usage

### Alerts (Recommended)
- Pod restart count > 3 in 5 minutes
- Memory usage > 80%
- HPA at max replicas
- MongoDB connection errors
- Response time > 2 seconds

---

## 🎯 Quick Reference

### Deployment Order
1. Namespace → ServiceAccounts → PVC
2. ConfigMap → Secrets
3. Redis → Game Backend
4. HPA → Monitoring

### Common Commands
```bash
# Deploy all
kubectl apply -f .

# Delete all
kubectl delete -f .

# Get everything
kubectl get all -n game-app

# Watch pods
kubectl get pods -n game-app -w

# Follow logs
kubectl logs -f deployment/game-backend -n game-app

# Port forward (local testing)
kubectl port-forward svc/game-backend 8080:80 -n game-app

# Get events
kubectl get events -n game-app --sort-by='.lastTimestamp'

# Get pod YAML
kubectl get pod <pod-name> -n game-app -o yaml
```

### Important Endpoints
- **Health Check**: `http://<external-ip>/api/health`
- **API Base**: `http://<external-ip>/api`
- **Metrics**: `http://<external-ip>/metrics` (Prometheus format)

### Resource Names
- **Namespace**: `game-app`
- **Deployment**: `game-backend`
- **Service**: `game-backend`
- **HPA**: `game-backend-hpa`
- **ConfigMap**: `game-backend-config`
- **Secret**: `game-backend-secret`
- **PVC**: `uploads-pvc`

---

## 📚 Additional Resources

- **Kubernetes Docs**: https://kubernetes.io/docs/
- **AWS EKS Best Practices**: https://aws.github.io/aws-eks-best-practices/
- **HPA Guide**: https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
- **Prometheus Operator**: https://prometheus-operator.dev/

---

## 📝 Summary

This Kubernetes configuration provides:

- ✅ **Production-ready** game backend deployment
- ✅ **Auto-scaling** (HPA for pods, Cluster Autoscaler for nodes)
- ✅ **Persistent storage** (EBS volumes)
- ✅ **Redis caching** layer
- ✅ **MongoDB Atlas** integration
- ✅ **Load balancing** (AWS NLB)
- ✅ **Health checks** (startup, readiness, liveness)
- ✅ **Monitoring** (Prometheus metrics)
- ✅ **Secure secrets** management

**Total Files**: 25 configuration files  
**Namespaces**: `game-app`, `kube-system`, `monitoring`  
**External Dependencies**: MongoDB Atlas, AWS GameLift, Docker Hub  
**Deployment Time**: ~5-10 minutes

---

**Document Created**: November 5, 2025  
**Version**: 1.0  
**Maintained By**: DevOps Team

---

