# Resource Planning Guide: Monitoring Stack & Node Sizing

## 📊 Current Resource Analysis

### Monitoring Stack Resources (After Increase)
| Component | Memory Request | Memory Limit | CPU Request | CPU Limit |
|-----------|---------------|--------------|-------------|-----------|
| Prometheus | 1Gi | 4Gi | 200m | 2 cores |
| Grafana | 512Mi | 2Gi | 100m | 500m |
| AlertManager | 128Mi | 256Mi | 50m | 200m |
| Node Exporter | ~50Mi/node | ~100Mi/node | ~50m/node | ~100m/node |
| kube-state-metrics | ~100Mi | ~200Mi | ~50m | ~200m |
| Prometheus Operator | ~150Mi | ~300Mi | ~100m | ~300m |
| **Total** | **~1.8Gi** | **~6.5Gi** | **~450m** | **~3 cores** |

### Game Backend Resources (Max 15 pods)
| Resource | Request | Limit |
|----------|---------|-------|
| Memory | 7.5Gi (15 × 512Mi) | 30Gi (15 × 2Gi) |
| CPU | 3.75 cores (15 × 250m) | 15 cores (15 × 1) |

### Other Services
| Service | Memory | CPU |
|---------|--------|-----|
| Redis | 256Mi / 512Mi | 200m / 500m |
| System (CoreDNS, etc.) | ~500Mi | ~500m |

### Total Cluster Requirements (Max Load)
- **Memory Requests**: ~10Gi (fits on 3-4 t3.medium nodes)
- **Memory Limits**: ~37Gi (needs 10+ nodes if all hit limits)
- **CPU Requests**: ~5 cores (fits on 3 nodes)
- **CPU Limits**: ~18 cores (needs 9+ nodes if all hit limits)

---

## 🎯 Solution Options

### ✅ **Option 1: Separate Monitoring Node Group** (RECOMMENDED)

**What it does:**
- Creates dedicated `t3.medium` nodes (1-2 nodes) for monitoring stack
- Uses Kubernetes taints/tolerations to isolate monitoring pods
- Game backend pods run on separate nodes

**Benefits:**
- ✅ Monitoring doesn't compete with game backend
- ✅ Predictable monitoring performance
- ✅ Can use smaller nodes for monitoring (t3.small)
- ✅ Production best practice
- ✅ Easy to scale independently

**Cost:**
- +1 t3.medium node: ~$30/month
- Total: ~$90/month (2 app nodes + 1 monitoring node)

**Implementation:**
```bash
# 1. Apply Terraform changes
cd Devops-harsh/terraform-India
terraform apply

# 2. Update Prometheus stack (already configured with nodeSelector)
helm upgrade prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring \
  -f ../k8s/prometheus-stack-values.yaml
```

**Files Modified:**
- `terraform-India/monitoring-nodes.tf` (new)
- `k8s/prometheus-stack-values.yaml` (added nodeSelector/tolerations)

---

### Option 2: Use Larger Nodes (t3.large)

**What it does:**
- Change node instance type from `t3.medium` (2 vCPU, 4GB) to `t3.large` (2 vCPU, 8GB)
- More memory per node = more pods fit

**Benefits:**
- ✅ Simple change (one line in Terraform)
- ✅ More headroom for all workloads
- ✅ Better for high-memory applications

**Drawbacks:**
- ❌ More expensive (~$60/node vs ~$30/node)
- ❌ Monitoring still competes with backend
- ❌ Less granular scaling

**Cost:**
- 3 t3.large nodes: ~$180/month (vs ~$90/month for t3.medium)

**Implementation:**
```hcl
# terraform-India/node.tf
instance_types = ["t3.large"]  # Change from t3.medium
```

---

### Option 3: Keep Current Setup (Works, but tight)

**What it does:**
- Keep using t3.medium for everything
- Cluster Autoscaler adds nodes as needed (up to 10 nodes)

**Benefits:**
- ✅ No changes needed
- ✅ Cost-effective at low load
- ✅ Auto-scales when needed

**Drawbacks:**
- ❌ Monitoring competes with backend during heavy load
- ❌ May need 10 nodes at peak (expensive)
- ❌ Less predictable performance

**Cost:**
- 2-3 nodes (normal): ~$60-90/month
- 10 nodes (peak): ~$300/month

**When to use:**
- Development/testing environments
- Low-traffic production
- Cost-sensitive deployments

---

### Option 4: Reduce Monitoring Resources (NOT RECOMMENDED)

**What it does:**
- Reduce Prometheus memory back to 2Gi
- Reduce Grafana memory back to 1Gi

**Why NOT recommended:**
- ❌ Will crash again during heavy load
- ❌ Defeats the purpose of the fix
- ❌ Monitoring becomes unreliable

---

## 🏆 **Recommended Approach: Option 1 (Separate Monitoring Nodes)**

### Why This is Best:

1. **Isolation**: Monitoring doesn't affect game performance
2. **Predictability**: Monitoring always has dedicated resources
3. **Cost-Effective**: Only +1 node (~$30/month)
4. **Scalability**: Can scale monitoring and app independently
5. **Production-Ready**: Industry best practice

### Implementation Steps:

1. **Apply Terraform** (creates monitoring node group):
   ```bash
   cd Devops-harsh/terraform-India
   terraform apply
   ```

2. **Update Prometheus Stack** (schedules on monitoring nodes):
   ```bash
   helm upgrade prometheus-stack prometheus-community/kube-prometheus-stack \
     -n monitoring \
     -f ../k8s/prometheus-stack-values.yaml
   ```

3. **Verify**:
   ```bash
   # Check monitoring pods are on monitoring nodes
   kubectl get pods -n monitoring -o wide
   
   # Check nodes
   kubectl get nodes -l role=monitoring
   kubectl get nodes -l role=general
   ```

---

## 📈 Future Scaling Considerations

### When to Scale Up:

1. **Game Backend**: HPA already handles (2-15 pods)
2. **Monitoring Nodes**: 
   - Add 2nd node if Prometheus uses >80% memory
   - Monitor with: `kubectl top pods -n monitoring`
3. **Application Nodes**: 
   - Cluster Autoscaler handles (2-10 nodes)
   - Scales based on pod requests

### Cost Optimization:

- **Development**: Use Option 3 (shared nodes, 2-3 nodes)
- **Production**: Use Option 1 (separate monitoring, 3-4 nodes total)
- **High Traffic**: Use Option 2 (larger nodes, 3-5 nodes)

---

## 🔍 Monitoring Resource Usage

### Check Current Usage:
```bash
# Monitoring namespace
kubectl top pods -n monitoring

# All namespaces
kubectl top nodes
kubectl top pods --all-namespaces

# Resource requests vs usage
kubectl describe nodes
```

### Set Up Alerts:
- Prometheus memory > 3Gi (75% of 4Gi limit)
- Grafana memory > 1.5Gi (75% of 2Gi limit)
- Node memory > 3.2Gi (80% of 4Gi on t3.medium)

---

## ✅ Summary

**For Testing (Now):**
- ✅ Current setup works (Option 3)
- ✅ Cluster Autoscaler will add nodes as needed
- ✅ Monitor resource usage

**For Production (Future):**
- ✅ Implement Option 1 (separate monitoring nodes)
- ✅ Better isolation and predictability
- ✅ Only +$30/month cost

**Files Ready:**
- ✅ `terraform-India/monitoring-nodes.tf` (ready to apply)
- ✅ `k8s/prometheus-stack-values.yaml` (configured with nodeSelector)

