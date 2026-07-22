# CloudWatch Monitoring for Game Backend (EKS)

Replaces self-hosted **Prometheus + Grafana + Loki** with AWS-managed observability.

## What you get

| Capability | AWS service | Source |
|------------|-------------|--------|
| Container stdout logs (Pino JSON) | CloudWatch Logs | `amazon-cloudwatch-observability` add-on (Fluent Bit) |
| Pod CPU / memory / restarts | Container Insights | CloudWatch agent (add-on) |
| App KPIs (`game_backend_*`) | CloudWatch Metrics | ADOT collector → EMF |
| Dashboard | CloudWatch Dashboard | Terraform |
| Alarms | CloudWatch Alarms | Terraform |
| Errors / crashes | Sentry | unchanged |

## Quick deploy (India / ap-south-1)

```bash
cd ~/backend/Devops-harsh/k8s
chmod +x cloudwatch-deploy.sh
./cloudwatch-deploy.sh
```

Or step-by-step:

```bash
# 1. Terraform
cd ~/backend/Devops-harsh/terraform-India
terraform apply

# 2. ADOT collector (after addon creates amazon-cloudwatch namespace)
kubectl apply -f ~/backend/Devops-harsh/k8s/adot-collector.yaml
```

## Open the dashboard

```
https://ap-south-1.console.aws.amazon.com/cloudwatch/home?region=ap-south-1#dashboards/dashboard/GameBackend-EKS-ap-south-1
```

## Verify

```bash
# Metrics appearing (wait 1–2 min)
aws cloudwatch list-metrics --namespace GameBackend --region ap-south-1 \
  --query 'Metrics[*].MetricName' --output table

# ADOT collector healthy
kubectl logs -n amazon-cloudwatch deployment/adot-collector --tail=30

# Logs in CloudWatch
aws logs tail /aws/containerinsights/eks_cluster_ap_south_1/application \
  --region ap-south-1 --since 5m --filter-pattern "game-backend"
```

## Logs Insights queries

**All game-backend logs:**
```
fields @timestamp, kubernetes.pod_name, log
| filter kubernetes.namespace_name = "game-app"
| filter kubernetes.labels.app = "game-backend"
| sort @timestamp desc
| limit 100
```

**Purchase events (JSON in log field):**
```
filter kubernetes.namespace_name = "game-app"
| filter log like /PURCHASE/
| fields @timestamp, log
| sort @timestamp desc
```

**Filter by userId (when present in Pino JSON):**
```
filter kubernetes.namespace_name = "game-app"
| filter log like /"userId":"YOUR_USER_ID"/
| sort @timestamp desc
```

## Files

| File | Purpose |
|------|---------|
| `terraform-India/iam-cloudwatch-observability.tf` | IRSA for add-on + ADOT |
| `terraform-India/cloudwatch-observability.tf` | EKS add-on + log groups |
| `terraform-India/cloudwatch-dashboard.tf` | Dashboard + alarms |
| `terraform-India/cloudwatch-dashboard.json.tpl` | Dashboard widget layout |
| `k8s/adot-collector.yaml` | Prometheus scrape → CloudWatch EMF |
| `k8s/cloudwatch-deploy.sh` | One-shot deploy script |

## Remove old monitoring stack (after validation)

Only after CloudWatch dashboard shows metrics + logs for 24h:

```bash
# Remove Loki
helm uninstall loki -n monitoring

# Remove Prometheus/Grafana/Alertmanager
helm uninstall prometheus-stack -n monitoring
# OR if release name differs:
helm list -n monitoring

# Optional: delete monitoring node group to save cost
# (edit terraform-India/monitoring-nodes.tf desired_size=0, then terraform apply)

# Remove leftover PVCs if any
kubectl delete pvc -n monitoring --all
```

## Cost notes (approximate, 5 pods)

| Item | Estimate |
|------|----------|
| Container Insights | ~$0.30/pod/month + metrics |
| Log ingestion | ~$0.50/GB |
| Custom metrics (EMF) | First 10k free, then $0.30/metric/month |
| Dashboard / alarms | Minimal |

## Limitations vs Grafana

- No click-through drill-down from metric → log (use Logs Insights manually)
- HTTP metrics grouped by `status_code` only (route labels dropped to control cardinality/cost)
- Histogram p95 latency not exported to CloudWatch in v1 (use Container Insights or add later)

## Rollout to other regions

Copy the three Terraform files to each `terraform-{Region}/` stack and update:
- IAM role name suffix (region)
- `adot-collector.yaml` `AWS_REGION` and IRSA role ARN
