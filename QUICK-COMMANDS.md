# ⚡ Quick Commands Cheat Sheet

**Copy-paste ready commands for common operations**

---

## 🚀 Deploy Everything (From Scratch)

```bash
# 1. Terraform
cd ./terraform-India
terraform init
terraform apply -auto-approve

# 2. kubectl
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1

# 3. Controllers
cd ./secrets-migration && bash 03-install-external-secrets.sh
helm repo add eks https://aws.github.io/eks-charts && helm repo update
VPC_ID=$(cd ./terraform-India && terraform output -raw vpc_id)
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=eks_cluster_ap_south_1 \
  --set serviceAccount.create=true \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=arn:aws:iam::YOUR_AWS_ACCOUNT_ID:role/AWSLoadBalancerControllerIAMRole-ap-south-1 \
  --set region=ap-south-1 \
  --set vpcId=$VPC_ID

# 4. Application
cd ./k8s
kubectl create namespace game-app
kubectl apply -f secretstore.yaml
kubectl apply -f external-secrets.yaml
# Redis: Upstash (see documents/UPSTASH.md) — game-backend/upstash in Secrets Manager
kubectl apply -f game-backend-deployment.yaml
kubectl apply -f game-backend-service.yaml
kubectl apply -f game-backend-ingress-alb.yaml

# 5. Get URL
kubectl get ingress -n game-app
```

---

## 🗑️ Destroy Everything

```bash
# 1. Delete application
kubectl delete namespace game-app

# If stuck, force remove finalizers:
kubectl get namespace game-app -o json | jq '.spec.finalizers = []' | kubectl replace --raw /api/v1/namespaces/game-app/finalize -f -

# 2. Uninstall controllers
helm uninstall aws-load-balancer-controller -n kube-system
helm uninstall external-secrets -n external-secrets

# 2.5 Clean up Kubernetes-created security groups (⚠️ CRITICAL!)
cd ./terraform-India
VPC_ID=$(terraform output -raw vpc_id 2>/dev/null)
aws ec2 describe-security-groups --region ap-south-1 \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'SecurityGroups[?GroupName!=`default`].{ID:GroupId,Name:GroupName}' \
  --output table
# Delete each security group shown (k8s-* prefixed):
# aws ec2 delete-security-group --region ap-south-1 --group-id sg-XXXXXXXXX

# 3. Destroy Terraform
cd ./terraform-India
terraform destroy -auto-approve
```

---

## 📊 Check Status

```bash
# Nodes
kubectl get nodes

# All pods
kubectl get pods --all-namespaces

# Application status
kubectl get all -n game-app

# Ingress & ALB
kubectl get ingress -n game-app

# Logs
kubectl logs -n game-app -l app=game-backend --tail=50 -f
```

---

## 🔄 Common Operations

```bash
# Restart application
kubectl rollout restart deployment/game-backend -n game-app

# Scale application
kubectl scale deployment/game-backend --replicas=3 -n game-app

# Update image
kubectl set image deployment/game-backend game-backend=projectx2025/game-backend:NEW_VERSION -n game-app

# Get ALB URL
kubectl get ingress game-backend-ingress -n game-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Test health endpoint
ALB_URL=$(kubectl get ingress game-backend-ingress -n game-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl http://$ALB_URL/api/health
```

---

## 🐛 Troubleshooting

```bash
# Check pod issues
kubectl describe pod -n game-app POD_NAME

# Check events
kubectl get events -n game-app --sort-by='.lastTimestamp'

# Check controller logs
kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller --tail=50

# Check target health
TARGET_GROUP_ARN=$(aws elbv2 describe-target-groups --region ap-south-1 --query 'TargetGroups[?contains(TargetGroupName, `gameapp`)].TargetGroupArn' --output text)
aws elbv2 describe-target-health --region ap-south-1 --target-group-arn $TARGET_GROUP_ARN
```

---

## 📝 Files Location

```
./
├── terraform-India/          # Infrastructure code
│   ├── *.tf                  # Terraform files
│   └── security-group-alb.tf # NEW: Automated security rule
├── k8s/                      # Kubernetes manifests
│   ├── game-backend-deployment.yaml
│   ├── game-backend-service.yaml
│   ├── game-backend-ingress-alb.yaml
│   ├── redis-*.yaml
│   ├── secretstore.yaml
│   └── external-secrets.yaml
├── secrets-migration/
│   └── 03-install-external-secrets.sh
└── DEPLOYMENT-AND-TEARDOWN-GUIDE.txt  # Full documentation
```
