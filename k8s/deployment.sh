#!/bin/bash

# When Updating Secrets
# Update ONLY in AWS Secrets Manager
# Force External Secrets to sync:
#     kubectl annotate externalsecret NAME -n game-app force-sync=$(date +%s) --overwrite
# Rollout restart the deployment:
#     kubectl rollout restart deployment/game-backend -n game-app
cd ./k8s
#run once the cluster is ready --- 03-install-external-secrets.sh
# Create namespace and basic resources
echo "Creating namespace and configuring basic resources..."
kubectl apply -f namespace.yml 
kubectl apply -f serviceaccount-ebs.yaml 
kubectl apply -f ebs-csi-controller-sa.yaml 
kubectl apply -f uploads-pvc.yaml
kubectl apply -f configmap.yaml

# Apply Docker Hub secret for private repository access
echo "Configuring Docker Hub secret for private repository..."
kubectl apply -f dockerhub-secret.yaml

# --- EXTERNAL SECRETS OPERATOR SETUP ---
echo "Applying External Secrets Operator configuration..."
kubectl apply -f secretstore.yaml
kubectl apply -f external-secrets.yaml

# Wait for secrets to sync before deploying dependent apps
sleep 10

# Redis: Upstash (see documents/UPSTASH.md) — no in-cluster Redis
kubectl apply -f game-backend-deployment.yaml 
kubectl apply -f game-backend-service.yaml

# Wait a moment for the deployment to stabilize
echo "Waiting for deployment to stabilize..."
sleep 15

# Apply HPA after deployment is ready
echo "Deploying HPA for autoscaling..."
kubectl apply -f hpa.yaml

# Deploy Cluster Autoscaler (for node autoscaling)
echo "Deploying Cluster Autoscaler..."
kubectl apply -f cluster-autoscaler-serviceaccount.yaml
kubectl apply -f cluster-autoscaler-rbac.yaml
kubectl apply -f cluster-autoscaler-deployment.yaml

kubectl get all -n game-app

echo ""
echo "🚀 Deployment complete! Monitor your HPA with:"
kubectl get hpa game-backend-hpa -n game-app


# Monitoring: use ./cloudwatch-deploy.sh (see CLOUDWATCH-MONITORING.md)
# Legacy Prometheus/Grafana/Loki: ../deprecated/prometheus-grafana-loki/

# ============================================================================
# MONITORING — use CloudWatch (default)
# ============================================================================
# ./cloudwatch-deploy.sh
# See CLOUDWATCH-MONITORING.md
#
# Legacy Prometheus + Grafana + Loki (deprecated):
#   ../deprecated/prometheus-grafana-loki/
# ============================================================================
# Uncomment below ONLY to restore the old self-hosted stack:
#
# DEPRECATED_K8S=../deprecated/prometheus-grafana-loki/k8s
# helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
# helm repo update
# kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
# helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
#   -n monitoring -f "$DEPRECATED_K8S/prometheus-stack-values.yaml" --wait --timeout 10m
# kubectl apply -f "$DEPRECATED_K8S/prometheus-selector-patch.yaml"
# kubectl apply -f "$DEPRECATED_K8S/game-backend-servicemonitor.yaml"
# ============================================================================

#SMTP_PASSWORD="CHANGE_ME" ./deployment.sh 

