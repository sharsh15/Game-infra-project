#!/usr/bin/env bash
# Deploy CloudWatch monitoring for game-backend on EKS (India)
# Replaces: kube-prometheus-stack, Loki, Grafana (after validation)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="${SCRIPT_DIR}/../terraform-India"
REGION="ap-south-1"
CLUSTER="eks_cluster_ap_south_1"
ACCOUNT_ID="YOUR_AWS_ACCOUNT_ID"

echo "=========================================="
echo "CloudWatch Monitoring Setup"
echo "=========================================="
echo "Region:  ${REGION}"
echo "Cluster: ${CLUSTER}"
echo ""

# --- Phase 1: Terraform (addon + IAM + dashboard + alarms) ---
echo "📦 Phase 1: Terraform apply (CloudWatch observability)..."
cd "${TERRAFORM_DIR}"
terraform init -input=false
terraform apply -auto-approve \
  -target=aws_iam_role.cloudwatch_observability \
  -target=aws_iam_role_policy_attachment.cloudwatch_observability_agent \
  -target=aws_iam_policy.adot_collector \
  -target=aws_iam_role.adot_collector \
  -target=aws_iam_role_policy_attachment.adot_collector \
  -target=aws_cloudwatch_log_group.container_insights_application \
  -target=aws_cloudwatch_log_group.container_insights_performance \
  -target=aws_cloudwatch_log_group.game_backend_metrics_emf \
  -target=aws_cloudwatch_log_group.eks_control_plane \
  -target=aws_eks_addon.amazon_cloudwatch_observability \
  -target=aws_cloudwatch_dashboard.game_backend \
  -target=aws_cloudwatch_metric_alarm.game_backend_pod_restarts \
  -target=aws_cloudwatch_metric_alarm.game_backend_high_cpu \
  -target=aws_cloudwatch_metric_alarm.mongodb_disconnected

DASHBOARD_NAME=$(terraform output -raw cloudwatch_dashboard_name 2>/dev/null || echo "GameBackend-EKS-ap-south-1")
ADOT_ROLE_ARN=$(terraform output -raw adot_collector_role_arn 2>/dev/null || echo "arn:aws:iam::${ACCOUNT_ID}:role/AmazonEKS_ADOT_Collector-ap-south-1")

echo ""
echo "✅ Terraform complete"
echo ""

# --- Phase 2: Wait for amazon-cloudwatch namespace ---
echo "⏳ Phase 2: Waiting for amazon-cloudwatch-observability add-on..."
aws eks update-kubeconfig --region "${REGION}" --name "${CLUSTER}" >/dev/null

for i in $(seq 1 30); do
  if kubectl get namespace amazon-cloudwatch >/dev/null 2>&1; then
    echo "✅ amazon-cloudwatch namespace ready"
    break
  fi
  echo "   waiting... (${i}/30)"
  sleep 10
done

# --- Phase 3: ADOT collector (Prometheus → CloudWatch EMF) ---
echo ""
echo "📊 Phase 3: Deploying ADOT collector..."
sed "s|arn:aws:iam::YOUR_AWS_ACCOUNT_ID:role/AmazonEKS_ADOT_Collector-ap-south-1|${ADOT_ROLE_ARN}|g" \
  "${SCRIPT_DIR}/adot-collector.yaml" | kubectl apply -f -

kubectl rollout status deployment/adot-collector -n amazon-cloudwatch --timeout=120s

echo ""
echo "=========================================="
echo "✅ CloudWatch monitoring deployed!"
echo "=========================================="
echo ""
echo "🌐 CloudWatch Dashboard:"
echo "   https://${REGION}.console.aws.amazon.com/cloudwatch/home?region=${REGION}#dashboards/dashboard/${DASHBOARD_NAME}"
echo ""
echo "📋 Application logs (Logs Insights):"
echo "   Log group: /aws/containerinsights/${CLUSTER}/application"
echo ""
echo "📈 Custom metrics namespace: GameBackend"
echo ""
echo "Verify metrics (wait ~2 min after deploy):"
echo "   aws cloudwatch list-metrics --namespace GameBackend --region ${REGION} --query 'Metrics[0:5].MetricName'"
echo ""
echo "Verify ADOT collector:"
echo "   kubectl logs -n amazon-cloudwatch deployment/adot-collector --tail=20"
echo ""
echo "After 24h validation, remove old stack:"
echo "   helm uninstall loki -n monitoring"
echo "   helm uninstall prometheus-stack -n monitoring   # or kube-prometheus-stack"
echo "   See k8s/CLOUDWATCH-MONITORING.md for full teardown"
