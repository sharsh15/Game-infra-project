# Monitoring Nodes Setup Guide

## 📋 Quick Summary

**Problem**: After increasing Prometheus (2Gi → 4Gi) and Grafana (1Gi → 2Gi) memory, monitoring competes with game backend pods for resources on t3.medium nodes.

**Solution**: Create dedicated monitoring node group (1-2 nodes) to isolate monitoring stack.

**Cost**: +$30/month (1 additional t3.medium node)

---

## 🎯 Current Situation

### Resource Usage Analysis

**Monitoring Stack (Total):**
- Memory Requests: ~1.8Gi
- Memory Limits: ~6.5Gi
- CPU Requests: ~450m
- CPU Limits: ~3 cores

**Game Backend (Max 15 pods):**
- Memory Requests: 7.5Gi
- Memory Limits: 30Gi
- CPU Requests: 3.75 cores
- CPU Limits: 15 cores

**Total Cluster Needs:**
- Memory Requests: ~10Gi (fits on 3-4 t3.medium nodes) ✅
- Memory Limits: ~37Gi (needs 10+ nodes if all hit limits) ⚠️

### Will It Work Now?

**YES** - Current setup works because:
- Kubernetes schedules based on **requests** (not limits)
- Requests total ~10Gi, which fits on 3-4 nodes
- Cluster Autoscaler will add nodes as needed (up to 10 nodes)
- Limits are maximums - pods can use up to limits if available

**BUT** - During heavy load:
- Monitoring and backend compete for resources
- May need 10 nodes at peak (expensive: ~$300/month)
- Less predictable performance

---

## ✅ Recommended Solution: Separate Monitoring Nodes

### Benefits

1. **Isolation**: Monitoring doesn't affect game performance
2. **Predictability**: Monitoring always has dedicated resources
3. **Cost-Effective**: Only +$30/month (1 node)
4. **Scalability**: Can scale monitoring and app independently
5. **Production-Ready**: Industry best practice

### Implementation Steps

#### Step 1: Apply Terraform (Create Monitoring Node Group)

```bash
cd Devops-harsh/terraform-India
terraform plan  # Review changes
terraform apply  # Creates monitoring node group
```

**What it creates:**
- 1 dedicated t3.medium node for monitoring
- Label: `role=monitoring`
- Scales: 1-2 nodes (min=1, max=2)

#### Step 2: Apply Taints (Optional - Restrict Scheduling)

After nodes are created, apply taints to prevent non-monitoring pods:

```bash
# Apply taint to monitoring nodes
kubectl taint nodes -l role=monitoring monitoring=true:NoSchedule

# Verify
kubectl get nodes -l role=monitoring --show-labels
```

**Note**: Taints are optional. If you skip this, nodeSelector alone will work (monitoring pods prefer monitoring nodes, but other pods can still schedule there if needed).

#### Step 3: Update Prometheus Stack (Schedule on Monitoring Nodes)

```bash
# Uncomment nodeSelector/tolerations in prometheus-stack-values.yaml first!
# Then upgrade:
helm upgrade prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring \
  -f Devops-harsh/k8s/prometheus-stack-values.yaml

# Verify pods are on monitoring nodes
kubectl get pods -n monitoring -o wide
```

**To enable nodeSelector** (edit `prometheus-stack-values.yaml`):
```yaml
# Uncomment these sections:
prometheus:
  prometheusSpec:
    nodeSelector:
      role: monitoring
    tolerations:
      - key: monitoring
        operator: Equal
        value: "true"
        effect: NoSchedule
```

Do the same for:
- `grafana.nodeSelector` / `grafana.tolerations`
- `alertmanager.alertmanagerSpec.nodeSelector` / `tolerations`
- `kubeStateMetrics.nodeSelector` / `tolerations`
- `prometheusOperator.nodeSelector` / `tolerations`

#### Step 4: Verify

```bash
# Check monitoring pods are on monitoring nodes
kubectl get pods -n monitoring -o wide

# Check node labels
kubectl get nodes -l role=monitoring
kubectl get nodes -l role=general

# Check resource usage
kubectl top nodes
kubectl top pods -n monitoring
```

---

## 📊 Cost Comparison

| Setup | Nodes | Monthly Cost | Notes |
|-------|-------|--------------|-------|
| **Current (Shared)** | 2-3 | $60-90 | Works, but tight |
| **Current (Peak)** | 10 | $300 | All pods compete |
| **With Monitoring Nodes** | 3-4 | $90-120 | Isolated, predictable |

**Savings**: Monitoring nodes prevent need for 10 nodes at peak = **$180/month savings**

---

## 🔄 Alternative Options

### Option 2: Use Larger Nodes (t3.large)

**Change in Terraform:**
```hcl
# terraform-India/node.tf
instance_types = ["t3.large"]  # 2 vCPU, 8GB RAM (vs 4GB)
```

**Cost**: 3 nodes × $60 = $180/month
**Drawback**: Monitoring still competes with backend

### Option 3: Keep Current Setup

**Works for:**
- Development/testing
- Low-traffic production
- Cost-sensitive deployments

**Cluster Autoscaler will:**
- Add nodes as needed (up to 10)
- Scale down when load decreases

---

## 📈 Future Scaling

### When to Add 2nd Monitoring Node

Add if Prometheus memory usage > 3Gi (75% of 4Gi limit):

```bash
# Check Prometheus memory
kubectl top pods -n monitoring | grep prometheus

# If > 3Gi, update Terraform:
# terraform-India/monitoring-nodes.tf
# scaling_config { desired_size = 2 }
```

### Monitoring Resource Usage

```bash
# Set up alerts in Prometheus:
# - Prometheus memory > 3Gi (75% of 4Gi)
# - Grafana memory > 1.5Gi (75% of 2Gi)
# - Node memory > 3.2Gi (80% of 4Gi on t3.medium)
```

---

## ✅ Summary

**For Testing (Now):**
- ✅ Current setup works (shared nodes)
- ✅ Cluster Autoscaler handles scaling
- ✅ Monitor resource usage

**For Production (Recommended):**
- ✅ Implement separate monitoring nodes
- ✅ Better isolation and predictability
- ✅ Only +$30/month cost
- ✅ Prevents resource competition

**Files Ready:**
- ✅ `terraform-India/monitoring-nodes.tf` (ready to apply)
- ✅ `k8s/prometheus-stack-values.yaml` (nodeSelector commented, ready to uncomment)

---

## 🚀 Quick Start Commands

```bash
# 1. Create monitoring nodes
cd Devops-harsh/terraform-India
terraform apply

# 2. (Optional) Apply taints
kubectl taint nodes -l role=monitoring monitoring=true:NoSchedule

# 3. Uncomment nodeSelector in prometheus-stack-values.yaml
# Then upgrade:
helm upgrade prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring \
  -f ../k8s/prometheus-stack-values.yaml

# 4. Verify
kubectl get pods -n monitoring -o wide
kubectl get nodes -l role=monitoring
```

