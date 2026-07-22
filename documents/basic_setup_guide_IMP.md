# Basic Setup Guide (IMPORTANT)

End-to-end checklist for provisioning and validating every region (India, Frankfurt, N.Virginia, Seoul). Follow the order strictly.

---

## 1. Terraform Infrastructure

1. `cd Devops-harsh/terraform-<REGION>`
2. `terraform init` *(first run only)*
3. `terraform plan -out=tfplan`
4. `terraform apply tfplan`
5. Verify resources in AWS:
   - VPC/subnets/NAT/IGW
   - EKS cluster + node groups (`private-nodes-*`, `monitoring-nodes-*`)

> Repeat for every region before moving on.

---

## 2. Kubernetes Access

1. Update kubeconfig:
   ```bash
   aws eks update-kubeconfig --region <region> --name <cluster_name>
   ```
2. Confirm connectivity: `kubectl get nodes`
3. Taint monitoring nodes (run once per region):
   ```bash
   kubectl taint nodes -l role=monitoring monitoring=true:NoSchedule --overwrite
   ```

---

## 3. Base Kubernetes Deploy

From `Devops-harsh/k8s`:

1. Apply secrets/configs (`configmap.yaml`, `secrets` if any).
2. Deploy Redis:
   ```bash
   kubectl apply -f redis-statefulset.yaml
   kubectl apply -f redis-service.yaml
   kubectl apply -f redis-pdb.yaml
   ```
3. Deploy backend + service:
   ```bash
   kubectl apply -f game-backend-deployment.yaml
   kubectl apply -f game-backend-service.yaml
   ```
4. Apply HPA:
   ```bash
   kubectl apply -f hpa.yaml
   ```
5. Deploy Cluster Autoscaler manifests (`cluster-autoscaler-*.yaml`).
6. Run `deployment.sh` if you prefer the scripted bundle.

---

## 4. Monitoring Stack

1. Ensure Helm repo installed (`kube-prometheus-stack`).
2. Update `prometheus-stack-values.yaml` with region-specific LB annotations if needed.
3. Install/upgrade:
   ```bash
   helm upgrade --install prometheus-stack \
     prometheus-community/kube-prometheus-stack \
     -n monitoring --create-namespace \
     -f prometheus-stack-values.yaml
   ```
4. Confirm pods land on monitoring nodes (`kubectl get pods -n monitoring -o wide`).
5. Import dashboards:
   ```bash
   cd dashboard
   ./import-all-dashboards.sh
   ```

---

## 5. Validation Checklist

- [ ] `kubectl get nodes` → general + monitoring nodes Ready
- [ ] Backend pods Running (>=2) on general nodes
- [ ] Redis pod Running, PVC bound, `safe-to-evict=false`
- [ ] HPA status healthy (`kubectl get hpa -n game-app`)
- [ ] Cluster Autoscaler deployment Running in `kube-system`
- [ ] Grafana/Prometheus LoadBalancers reachable (HTTP)
- [ ] Dashboards populated with metrics
- [ ] Optional: run load test to trigger HPA + node autoscaler

---

## 6. Notes & Tips

- Always destroy resources region-by-region (`terraform destroy`) to avoid orphaned AWS objects.
- When updating HPA behavior or Docker image tags, do it in *every* region’s k8s manifests.
- Keep `monitoring-nodes` taint in sync; if nodes are replaced, re-taint.
- Document any manual overrides (e.g., HTTPS listeners, IAM changes) in `documents/`.

This guide is the single source of truth; update it whenever the deployment process changes.

