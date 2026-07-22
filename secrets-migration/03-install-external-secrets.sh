#!/bin/bash
# =============================================================================
# PHASE 2: Install External Secrets Operator
# =============================================================================
# This installs the External Secrets Operator in your cluster
# It will sync secrets from AWS Secrets Manager to Kubernetes

set -e

REGION="ap-south-1"
IAM_ROLE_ARN=""  # Will be filled after Terraform apply

echo "🔧 Installing External Secrets Operator"
echo "========================================"
echo ""

# =============================================================================
# 1. Add External Secrets Helm Repository
# =============================================================================
echo "1️⃣  Adding External Secrets Helm repository..."
helm repo add external-secrets https://charts.external-secrets.io
helm repo update

# =============================================================================
# 2. Install External Secrets Operator
# =============================================================================
echo "2️⃣  Installing External Secrets Operator..."
helm upgrade --install external-secrets \
  external-secrets/external-secrets \
  --namespace external-secrets \
  --create-namespace \
  --set installCRDs=true \
  --wait \
  --timeout 5m

echo ""
echo "⏳ Waiting for External Secrets Operator to be ready..."
kubectl wait --for=condition=ready pod \
  -l app.kubernetes.io/name=external-secrets \
  -n external-secrets \
  --timeout=300s

echo ""
echo "✅ External Secrets Operator installed successfully!"
echo ""
echo "📋 Verify installation:"
echo "   kubectl get pods -n external-secrets"
echo "   kubectl get crd | grep external-secrets"
echo ""
echo "⚠️  NEXT STEP: Apply IAM role to ServiceAccount"
echo "   You need the IAM role ARN from Terraform output"
echo ""

