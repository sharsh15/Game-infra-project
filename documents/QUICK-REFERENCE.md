# 🎯 Quick Reference Guide

## 📋 Deployment Order (Copy-Paste Ready)

### 1. Infrastructure (Choose One)

**Single Region:**
```bash
cd terraform-India
terraform init && terraform plan -out=tfplan && terraform apply tfplan
aws eks update-kubeconfig --region ap-south-1 --name game-backend-cluster
```

**Multi-Region (All 4):**
```bash
# Global Accelerator
cd terraform-global && terraform init && terraform apply -auto-approve

# All Regions
cd ../terraform-India && terraform init && terraform apply -auto-approve
cd ../terraform-Frankfurt && terraform init && terraform apply -auto-approve  
cd ../terraform-N.Virginia && terraform init && terraform apply -auto-approve
cd ../terraform-Seoul && terraform init && terraform apply -auto-approve

# Configure kubectl
aws eks update-kubeconfig --region ap-south-1 --name game-backend-cluster --alias india
aws eks update-kubeconfig --region eu-central-1 --name game-backend-cluster --alias frankfurt
aws eks update-kubeconfig --region us-east-1 --name game-backend-cluster --alias virginia
aws eks update-kubeconfig --region ap-northeast-2 --name game-backend-cluster --alias seoul
```

### 2. Monitoring Stack
```bash
cd k8s
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm install prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace --values prometheus-stack-values.yaml --wait
```

### 3. Application Deployment
```bash
export SMTP_PASSWORD="your-password-here"
bash deployment.sh
```

### 4. Monitoring Configuration
```bash
kubectl apply -f game-backend-servicemonitor.yaml
kubectl patch prometheus prometheus-stack-kube-prom-prometheus -n monitoring --type merge -p "$(cat prometheus-selector-patch.yaml)"
bash import-dashboard.sh
```

---

## ✅ Verification Commands

### Check Infrastructure
```bash
kubectl get nodes                          # Nodes ready
kubectl get all -n game-app               # All pods running
kubectl get hpa -n game-app               # HPA active
kubectl get pvc -n game-app               # Storage ready
```

### Check Monitoring
```bash
kubectl get pods -n monitoring            # Monitoring stack ready
kubectl get servicemonitor -n game-app    # Metrics discovery
```

### Test Endpoints
```bash
kubectl get svc game-backend -n game-app  # Get LoadBalancer URL
curl https://your-lb-url/api/health        # Health check
curl https://your-lb-url/metrics           # Metrics endpoint
```

### Access Grafana
```bash
kubectl get secret prometheus-stack-grafana -n monitoring -o jsonpath="{.data.admin-password}" | base64 --decode
kubectl port-forward svc/prometheus-stack-grafana 3000:80 -n monitoring
# Open: http://localhost:3000 (admin / password-from-above)
```

---

## 🔧 Common Management Commands

### Scaling
```bash
kubectl scale deployment game-backend --replicas=5 -n game-app
kubectl get hpa game-backend-hpa -n game-app -w
```

### Updates
```bash
kubectl set image deployment/game-backend game-backend=projectx2025/game-backend:v9 -n game-app
kubectl rollout status deployment/game-backend -n game-app
```

### Debugging
```bash
kubectl logs -f deployment/game-backend -n game-app --tail=50
kubectl exec -it deployment/game-backend -n game-app -- /bin/bash
kubectl describe pod -l app=game-backend -n game-app
```

### Monitoring Access
```bash
# Grafana
kubectl port-forward svc/prometheus-stack-grafana 3000:80 -n monitoring

# Prometheus  
kubectl port-forward svc/prometheus-stack-kube-prom-prometheus 9090:9090 -n monitoring

# Game Backend (for direct API access)
kubectl port-forward svc/game-backend 8080:80 -n game-app
```

---

## 🚨 Emergency Commands

### Restart Everything
```bash
kubectl rollout restart deployment/game-backend -n game-app
kubectl rollout restart statefulset/mongodb -n game-app
kubectl rollout restart statefulset/redis -n game-app
```

### Force Delete Stuck Pods
```bash
kubectl delete pod <pod-name> -n game-app --force --grace-period=0
```

### Reset HPA
```bash
kubectl delete hpa game-backend-hpa -n game-app
kubectl apply -f hpa.yaml
```

---

## 📊 Expected Metrics in Dashboard

After successful deployment, your Grafana dashboard should show:

- **Total Users**: 14 (or your actual count)
- **Active Users**: 0+ (based on recent logins)
- **Database Status**: MongoDB (1), Redis (1) - both green
- **Request Rate**: Active API calls per second
- **Response Time**: P95 < 100ms for health checks
- **CPU Usage**: < 20% average
- **Memory Usage**: < 50% of 1Gi limit
- **Error Rate**: < 1%

---

## 🎯 Production Readiness Checklist

### Before Go-Live
- [ ] Update all secrets with production values
- [ ] Configure proper SMTP credentials
- [ ] Set up DNS for LoadBalancer
- [ ] Configure SSL certificates
- [ ] Set up log aggregation
- [ ] Configure backup strategy
- [ ] Set up alerting rules
- [ ] Perform load testing
- [ ] Document runbooks

### Security
- [ ] Rotate default passwords
- [ ] Enable network policies
- [ ] Configure RBAC properly
- [ ] Scan images for vulnerabilities
- [ ] Enable audit logging
- [ ] Set up monitoring alerts

### Performance
- [ ] Tune resource limits
- [ ] Configure connection pooling
- [ ] Optimize database queries
- [ ] Set up caching strategy
- [ ] Configure CDN for static assets

This quick reference covers all essential commands for managing your game backend deployment! 🚀 