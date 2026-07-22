# Multi-Region Game Backend Infrastructure Commands

This document provides a comprehensive list of commands for managing the multi-region game backend infrastructure deployed across AWS regions using EKS, Global Accelerator, and other AWS services.

## AWS CLI Configuration

```bash
# Configure AWS CLI with your credentials
aws configure

# Verify AWS CLI configuration
aws sts get-caller-identity
```

## EKS Cluster Management

### Switching Between Clusters

```bash
# Switch to Frankfurt cluster
aws eks update-kubeconfig --region eu-central-1 --name eks_cluster_eu_central_1

# Switch to N. Virginia cluster
aws eks update-kubeconfig --region us-east-1 --name eks_cluster_us_east_1

# Switch to Seoul cluster
aws eks update-kubeconfig --region ap-northeast-2 --name eks_cluster_ap_northeast_2
```

### Cluster Information

```bash
# List all nodes in the current cluster
kubectl get nodes -o wide

# Get detailed information about nodes including provider IDs
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.providerID}{"\n"}{end}'

# Get all namespaces
kubectl get namespaces

# View cluster information
kubectl cluster-info
```

### Pod and Deployment Management

```bash
# List all pods in game-app namespace
kubectl get pods -n game-app

# Get detailed information about a specific pod
kubectl describe pod [POD_NAME] -n game-app

# View logs for a specific pod
kubectl logs [POD_NAME] -n game-app

# Execute a command in a pod
kubectl exec -it [POD_NAME] -n game-app -- /bin/bash

# Scale deployment manually
kubectl scale deployment game-backend -n game-app --replicas=3

# Restart deployment (rolling update)
kubectl rollout restart deployment game-backend -n game-app

# Check deployment status
kubectl rollout status deployment game-backend -n game-app
```

### Service Management

```bash
# List all services in game-app namespace
kubectl get services -n game-app

# Get detailed information about the game-backend service
kubectl describe service game-backend -n game-app

# Get LoadBalancer IP/hostname
kubectl get service game-backend -n game-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

## AWS EC2 and Network Commands

```bash
# Get public IP of a specific EC2 instance
aws ec2 describe-instances --instance-ids [INSTANCE_ID] --region [REGION] --query "Reservations[*].Instances[*].PublicIpAddress" --output text

# Get NAT Gateway public IPs
aws ec2 describe-nat-gateways --region [REGION] --query "NatGateways[*].NatGatewayAddresses[*].PublicIp" --output text

# List all load balancers
aws elbv2 describe-load-balancers --region [REGION]

# Describe target groups
aws elbv2 describe-target-groups --region [REGION]

# Check target health
aws elbv2 describe-target-health --target-group-arn [TARGET_GROUP_ARN] --region [REGION]

aws ec2 describe-nat-gateways --region [REGION] --filter "Name=vpc-id,Values=vpc-0e9ebb30339fbefb2" --query 'NatGateways[*].NatGatewayAddresses[*].PublicIp' --output text

aws ec2 describe-nat-gateways --region ap-south-1

```

## Terraform Infrastructure Management

### Global Accelerator

```bash
# Navigate to Global Accelerator directory
cd ./terraform-global

# Initialize Terraform
terraform init

# Plan changes
terraform plan

# Apply changes
terraform apply

# Get Global Accelerator outputs
terraform output global_accelerator_dns_name
terraform output global_accelerator_ip_addresses
```

### Regional Infrastructure

```bash
# Frankfurt (eu-central-1)
cd ./terraform-Frankfurt
terraform init
terraform plan
terraform apply

# N. Virginia (us-east-1)
cd ./terraform-N.Virginia
terraform init
terraform plan
terraform apply

# Seoul (ap-northeast-2)
cd ./terraform-Seoul
terraform init
terraform plan
terraform apply
```

## Kubernetes Deployment

```bash
# Deploy all resources to current cluster
cd ./k8s && chmod +x deployment.sh && ./deployment.sh

# Apply specific resources
kubectl apply -f namespace.yml
kubectl apply -f backend-secret.yaml
kubectl apply -f configmap.yaml
kubectl apply -f dockerhub-secret.yaml
kubectl apply -f aws-creds.yaml
kubectl apply -f smtp-secret.yaml
kubectl apply -f uploads-pvc.yaml
kubectl apply -f redis-statefulset.yaml
kubectl apply -f redis-service.yaml
kubectl apply -f game-backend-deployment.yaml
kubectl apply -f game-backend-service.yaml
kubectl apply -f hpa.yaml
```

## Monitoring and Troubleshooting

```bash
# Check pods status
kubectl get pods -n game-app

# Check HPA status
kubectl get hpa -n game-app

# View detailed HPA information
kubectl describe hpa game-backend-hpa -n game-app

# View resource usage
kubectl top nodes
kubectl top pods -n game-app

# Check persistent volume claims
kubectl get pvc -n game-app

# View events
kubectl get events -n game-app --sort-by='.lastTimestamp'

# Check logs for a specific pod
kubectl logs -f deployment/game-backend -n game-app

# Check pod health status
kubectl get pods -n game-app

# View detailed probe information
kubectl describe pod -n game-app <pod-name>

# Monitor events for probe failures
kubectl get events -n game-app --sort-by=.metadata.creationTimestamp

# Test health endpoints
curl http://a684c732cc4834358bcf8b8aa513e2de-d3bde7759e661d22.elb.ap-south-1.amazonaws.com/api/health
```

## Testing and Verification

```bash
# Test Global Accelerator endpoint
curl -I http://[GLOBAL_ACCELERATOR_DNS]/api/health

# Test specific regional endpoint
curl -I http://[REGIONAL_LB_DNS]/api/health

# Run load test (requires hey tool)
hey -n 100 -c 10 http://[GLOBAL_ACCELERATOR_DNS]/api/health

# Test Global Accelerator with script
cd ./terraform-global && ./test-global-accelerator.sh
```

## AWS GameLift Commands

```bash
# List GameLift fleets
aws gamelift list-fleets --region ap-northeast-2

# Describe a specific fleet
aws gamelift describe-fleet-attributes --fleet-ids [FLEET_ID] --region ap-northeast-2

# List matchmaking configurations
aws gamelift describe-matchmaking-configurations --region ap-northeast-2

# List matchmaking rule sets
aws gamelift describe-matchmaking-rule-sets --region ap-northeast-2
```

## Database Management

```bash
# Connect to MongoDB pod
kubectl exec -it $(kubectl get pods -n game-app -l app=mongodb -o jsonpath='{.items[0].metadata.name}') -n game-app -- mongo

# Connect to Redis pod
kubectl exec -it $(kubectl get pods -n game-app -l app=redis -o jsonpath='{.items[0].metadata.name}') -n game-app -- redis-cli -a MySecurePassword132

# Backup MongoDB data
kubectl exec -it $(kubectl get pods -n game-app -l app=mongodb -o jsonpath='{.items[0].metadata.name}') -n game-app -- mongodump --archive=/tmp/mongodb-backup.gz --gzip
kubectl cp game-app/$(kubectl get pods -n game-app -l app=mongodb -o jsonpath='{.items[0].metadata.name}'):/tmp/mongodb-backup.gz ./mongodb-backup.gz
```

## Cleanup and Uninstallation

```bash
# Delete Kubernetes resources
kubectl delete -f hpa.yaml -n game-app
kubectl delete -f game-backend-service.yaml -n game-app
kubectl delete -f game-backend-deployment.yaml -n game-app
kubectl delete -f redis-service.yaml -n game-app
kubectl delete -f redis-statefulset.yaml -n game-app
kubectl delete -f mongodb-service.yaml -n game-app
kubectl delete -f mongodb-statefulset.yaml -n game-app
kubectl delete -f uploads-pvc.yaml -n game-app
kubectl delete -f aws-creds.yaml -n game-app
kubectl delete -f backend-secret.yaml -n game-app
kubectl delete -f configmap.yaml -n game-app
kubectl delete -f namespace.yml

# Destroy Global Accelerator infrastructure
cd ./terraform-global
terraform destroy

# Destroy regional infrastructure
cd ./terraform-Frankfurt
terraform destroy

cd ./terraform-N.Virginia
terraform destroy

cd ./terraform-Seoul
terraform destroy
``` 




1. Create Monitoring Namespace
Apply to prometheus-s...
Run
Creates a dedicated namespace for all monitoring components
2. Add Prometheus Community Helm Repository
Apply to prometheus-s...
Run
Adds the official Prometheus Helm chart repository and updates it
3. Deploy Prometheus Stack (Prometheus + Grafana + Alertmanager)
Apply to prometheus-s...
Run
Deploys the complete monitoring stack with external LoadBalancer access and 30-day retention
4. Wait for Deployment to Complete
Apply to prometheus-s...
Run
Watches the pods until all are running (press Ctrl+C when all show Running status)
5. Get Service URLs
Apply to prometheus-s...
Run
Shows the external URLs for Prometheus and Grafana
6. Get Grafana Password
Apply to prometheus-s...
Run
Retrieves the Grafana admin password
7. Verify Prometheus is Scraping Your Backend
Apply to prometheus-s...
Run
Checks that service discovery is working for your game backend metrics
Login Details:
Grafana Username: admin
Grafana Password: prometheus-grafana-admin
Prometheus: Access via the LoadBalancer URL on port 9090
Grafana: Access via the LoadBalancer URL on port 80
The stack will automatically discover and scrape metrics from your game backend's /metrics endpoint!

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus-stack prometheus-community/kube-prometheus-stack -n monitoring -f prometheus-stack-values.yaml --create-namespace --set prometheusOperator.createCustomResource=true