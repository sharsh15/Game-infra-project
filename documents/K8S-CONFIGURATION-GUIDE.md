# Kubernetes Configuration Guide

This document provides detailed information about each Kubernetes configuration file in the `k8s/` folder and their purpose in the game backend infrastructure.

---

## 📂 **File Overview**

### 1. `namespace.yml`
**Purpose**: Creates the main Kubernetes namespace for the game application

**Details**:
- **Namespace Name**: `game-app`
- **What it does**: Isolates all game backend resources (deployments, services, secrets, configmaps) in a dedicated namespace for better organization and resource management
- **Labels**: `name: game-app`

**When to use**: This is the first file to apply when setting up the infrastructure. All other game backend resources are deployed into this namespace.

---

### 2. `configmap.yaml`
**Purpose**: Stores non-sensitive configuration data as environment variables for the game backend application

**Details**:
- **ConfigMap Name**: `game-backend-config`
- **Namespace**: `game-app`
- **What it contains**:
  - Node.js environment settings (PORT: 5000, NODE_ENV: production)
  - AWS Region and GameLift configuration (matchmaking queue, ARN)
  - Firebase service account details (project ID, URIs)
  - Redis connection settings (host, port - **passwords are in secrets**)
  - SMTP/Email configuration (Gmail SMTP - **passwords are in secrets**)
  - TEST_MODE flag for testing

**How it's used**: The deployment automatically injects all these values as environment variables into the game-backend container using `envFrom.configMapRef`.

**✅ Security**: Non-sensitive configuration only. All passwords, URIs, and private keys are stored in separate Kubernetes Secrets (`backend-secret.yaml`, `smtp-secret.yaml`, `aws-creds.yaml`).

---

### 3. `backend-secret.yaml`
**Purpose**: Stores sensitive application credentials and configuration data

**Details**:
- **Secret Name**: `game-backend-secret`
- **Type**: Opaque
- **Namespace**: `game-app`
- **What it contains**:
  - **MongoDB URI**: Complete connection string with credentials
  - **Redis**: Password and connection URL
  - **AWS Credentials**: Access keys, GameLift Fleet ID, matchmaking ARNs
  - **SMTP/Email**: Email user credentials
  - **Firebase**: Complete service account including private key
  - **CloudFront**: Domain, key pair ID, private key for signed URLs
  - **S3**: Bucket name for game assets

**How it's used**: The deployment references individual keys from this secret using `secretKeyRef` for specific environment variables.

**🔒 Security Best Practices**:
- Uses `stringData` for easier management (automatically base64 encoded by K8s)
- Should never be committed to Git (add to `.gitignore`)
- In production, consider using AWS Secrets Manager or HashiCorp Vault
- Rotate credentials regularly

---

### 4. `dockerhub-secret.yaml`
**Purpose**: Stores Docker Hub credentials for pulling private container images

**Details**:
- **Secret Name**: `dockerhub-secret`
- **Type**: `kubernetes.io/dockerconfigjson` (standard Docker registry auth type)
- **Namespace**: `game-app`
- **What it contains**:
  - Docker Hub username: `projectx2025`
  - Docker Hub access token (password)
  - Registry URL: `https://index.docker.io/v1/`

**How it's used**: Referenced in deployment spec as `imagePullSecrets` to authenticate when pulling container images from Docker Hub.

**⚠️ Important**: Use Docker access tokens (not passwords) for better security and easier rotation.

---

### 5. `smtp-secret.yaml`
**Purpose**: Stores SMTP credentials for sending emails

**Details**:
- **Secret Name**: `smtp-credentials`
- **Type**: Opaque
- **Namespace**: `game-app`
- **What it contains**:
  - `SMTP_PASSWORD`: Gmail app-specific password

**How it's used**: Deployment references this secret to authenticate with Gmail SMTP server for sending support emails, notifications, etc.

**📧 Note**: This uses Gmail app-specific password. Regular Gmail password won't work if 2FA is enabled.

---

### 6. `aws-creds.yaml`
**Purpose**: Stores AWS credentials for GameLift and other AWS services

**Details**:
- **Secret Name**: `aws-credentials`
- **Type**: Opaque
- **Namespace**: `game-app`
- **What it contains**:
  - AWS access key ID and secret access key
  - GameLift Fleet ID
  - GameLift matchmaking configuration ARN
  - GameLift matchmaking ruleset ARN
  - GameLift queue name

**How it's used**: Deployment injects these as environment variables for the game backend to interact with AWS GameLift matchmaking service.

**🔐 Security Note**: These credentials should have minimal IAM permissions (principle of least privilege) - only GameLift access required.

---

## 💾 **Storage Configuration**

### 7. `uploads-pvc.yaml`
**Purpose**: Creates a persistent volume claim for storing uploaded files

**Details**:
- **PVC Name**: `uploads-pvc`
- **Namespace**: `game-app`
- **Storage Class**: `gp2` (AWS EBS General Purpose SSD)
- **Access Mode**: `ReadWriteOnce` (can be mounted by single node)
- **Storage Size**: 5Gi

**How it's used**: Mounted in the game-backend deployment to persist uploaded files (user avatars, game assets, etc.) across pod restarts.

**📦 Storage Type**: Uses AWS EBS volumes which are automatically provisioned via the EBS CSI driver.

---

### 8. `serviceaccount-ebs.yaml` & `ebs-csi-controller-sa.yaml`
**Purpose**: Service account for AWS EBS CSI (Container Storage Interface) driver

**Details**:
- **ServiceAccount Name**: `ebs-csi-controller-sa`
- **Namespace**: `kube-system`
- **IAM Role**: Annotated with `arn:aws:iam::YOUR_AWS_ACCOUNT_ID:role/AmazonEKS_EBS_CSI_DriverRole`
- **Version**: 1.45.0

**How it works**:
- Uses IRSA (IAM Roles for Service Accounts) to grant EBS permissions
- Allows the CSI driver to create, attach, and delete EBS volumes dynamically
- Required for PVCs using `gp2` or `gp3` storage classes

**⚙️ Setup**: This is typically installed via EKS add-ons or Terraform. The IAM role must have `AmazonEBSCSIDriverPolicy` attached.

---

## 🚀 **Core Application Resources**

### 9. `game-backend-deployment.yaml`
**Purpose**: Main deployment for the game backend Node.js application

**Details**:
- **Deployment Name**: `game-backend`
- **Namespace**: `game-app`
- **Container Image**: `projectx2025/game-backend:v13-test` (always pulled from Docker Hub)
- **Replicas**: Managed by HPA (see `hpa.yaml`)
- **Container Port**: 5000

**Resource Limits**:
- **Requests**: 512Mi memory, 250m CPU
- **Limits**: 1Gi memory, 500m CPU

**Environment Configuration**:
- **ConfigMap**: `game-backend-config` (injected via `envFrom`)
- **Secrets**: Individual values from `backend-secret`, `aws-credentials`, `smtp-credentials`

**Health Probes**:
- **Startup Probe**: `/api/health` (40 attempts, 10s interval) - allows 400s for startup
- **Liveness Probe**: `/api/health` (checks every 10s, 3 failure threshold)
- **Readiness Probe**: `/api/health` (checks every 5s, 2 failure threshold)

**Volume Mounts**:
- `uploads-pvc` mounted at `/usr/src/app/uploads` for persistent file storage

**Monitoring**:
- Prometheus annotations for metrics scraping on port 5000

**Security**:
- Uses `imagePullSecrets` for private Docker registry access

---

### 10. `game-backend-service.yaml`
**Purpose**: Exposes the game backend deployment via AWS Network Load Balancer

**Details**:
- **Service Name**: `game-backend`
- **Type**: `LoadBalancer` (creates AWS NLB automatically)
- **Namespace**: `game-app`
- **Port Mapping**: 80 (external) → 5000 (container)

**AWS Load Balancer Configuration**:
- **Type**: Network Load Balancer (NLB) - Layer 4, high performance
- **Scheme**: `internet-facing` (public internet access)
- **Tags**: Environment=production, Service=game-backend, ManagedBy=eks

**Selector**: Routes traffic to pods with label `app: game-backend`

**📝 Note**: Commented sections show alternative configurations for local testing (NodePort) and simpler LoadBalancer setups.

---

## 🗄️ **Data Services (Redis & MongoDB)**

### 11. `redis-statefulset.yaml`
**Purpose**: Deploys Redis as a StatefulSet for caching and session management

**Details**:
- **StatefulSet Name**: `redis`
- **Namespace**: `game-app`
- **Image**: `redis:7.0-alpine` (lightweight Alpine Linux version)
- **Replicas**: 1 (single instance)
- **Port**: 6379

**Resource Limits**:
- **Requests**: 256Mi memory, 200m CPU
- **Limits**: 512Mi memory, 500m CPU

**Configuration**:
- **Persistence**: AOF (Append-Only File) enabled for data durability
- **Authentication**: Password protected (`MySecurePassword132`)
- **Storage**: 5Gi persistent volume (gp2 EBS) mounted at `/data`

**Health Checks**:
- **Readiness Probe**: `redis-cli ping` every 5s
- **Liveness Probe**: `redis-cli ping` every 10s

**📌 Why StatefulSet?**: Provides stable network identity and persistent storage per pod, essential for stateful applications like Redis.

---

### 12. `redis-service.yaml`
**Purpose**: ClusterIP service for Redis connectivity within the cluster

**Details**:
- **Service Name**: `redis-service`
- **Type**: ClusterIP (internal only, not exposed externally)
- **Port**: 6379
- **Selector**: Routes to pods with label `app: redis`

**Usage**: Game backend connects to Redis using connection string: `redis://:MySecurePassword132@redis-service:6379`

---

### 13. `mongodb-statefulset.yaml` & `mongodb-service.yaml`
**Purpose**: MongoDB StatefulSet configuration (currently not deployed)

**Status**: 🚫 **Not in use** - Application uses **MongoDB Atlas** (cloud-managed database) instead of self-hosted MongoDB.

**Why Atlas?**:
- Fully managed service (backups, updates, monitoring)
- Better scalability and reliability
- No operational overhead
- Connection via `MONGODB_URI` secret

**📝 Note**: The MongoDB k8s files are available for local development or if you need to switch to self-hosted MongoDB in the future.

---

## ⚡ **Autoscaling Configuration**

### 14. `hpa.yaml` (Horizontal Pod Autoscaler)
**Purpose**: Automatically scales game-backend pods based on CPU and memory usage

**Details**:
- **HPA Name**: `game-backend-hpa`
- **Target**: `game-backend` deployment
- **Min Replicas**: 2
- **Max Replicas**: 15

**Scaling Metrics**:
- **CPU**: Scale when average utilization > 60%
- **Memory**: Scale when average utilization > 70%

**Scaling Behavior**:
- **Scale Up**:
  - Aggressive: Double pods (100%) OR add 4 pods max
  - Quick response: 60s stabilization window
  - Use max policy for faster scaling during traffic spikes
  
- **Scale Down**:
  - Conservative: Remove 10% OR 2 pods max
  - Slow response: 300s (5 min) stabilization window
  - Prevents thrashing during fluctuating load

**📊 Requirements**: Metrics Server must be installed (typically via EKS add-ons or Terraform).

---

### 15. `cluster-autoscaler-serviceaccount.yaml`
**Purpose**: Service account for Cluster Autoscaler with AWS IAM permissions

**Details**:
- **ServiceAccount Name**: `cluster-autoscaler`
- **Namespace**: `kube-system`
- **IAM Role Annotation**: Links to AWS IAM role via IRSA (IAM Roles for Service Accounts)

**How it works**: Allows the Cluster Autoscaler pod to call AWS EC2 Auto Scaling APIs to add/remove nodes.

---

### 16. `cluster-autoscaler-rbac.yaml`
**Purpose**: Kubernetes RBAC permissions for Cluster Autoscaler

**Contains**:
- **ClusterRole**: Defines permissions (nodes, pods, events, configmaps, etc.)
- **ClusterRoleBinding**: Binds the ClusterRole to the service account

**Permissions Granted**:
- Read/update nodes and node status
- Watch pods, services, replicasets, daemonsets
- Create/update events for logging
- Manage configmaps for leader election

**Why needed**: Cluster Autoscaler needs to read cluster state and make scaling decisions.

---

### 17. `cluster-autoscaler-deployment.yaml`
**Purpose**: Deploys the Cluster Autoscaler application

**Details**:
- **Deployment Name**: `cluster-autoscaler`
- **Namespace**: `kube-system`
- **Image**: `registry.k8s.io/autoscaling/cluster-autoscaler:v1.31.0`
- **Replicas**: 1 (uses leader election for HA)

**Key Features**:
- **Priority**: `system-cluster-critical` (never evicted)
- **Security**: Runs as non-root user (65534)
- **Resource Limits**: 600Mi memory, 200m CPU

**Configuration Flags**:
- `--cloud-provider=aws`
- `--skip-nodes-with-system-pods=false`
- `--expander=least-waste` (cost optimization)
- `--balance-similar-node-groups`
- `--skip-nodes-with-local-storage=false`

**Health Probes**:
- Liveness probe on `/health-check` (port 8085)
- Checks every 30s

**⚙️ Requirements**: 
1. Node group must have autoscaling tags in Terraform
2. IAM role must have EC2 Auto Scaling permissions
3. IRSA (IAM Roles for Service Accounts) configured

**📝 Note**: These files were created but marked for removal per user request. Cluster Autoscaler is optional - HPA alone can handle pod scaling without node scaling.

---

## 📊 **Monitoring & Observability**

### 18. `game-backend-servicemonitor.yaml`
**Purpose**: Configures Prometheus to scrape metrics from the game backend

**Details**:
- **ServiceMonitor Name**: `game-backend`
- **Namespace**: `monitoring` (where Prometheus Operator lives)
- **Target Namespace**: `game-app` (where game-backend runs)

**Configuration**:
- **Scrape Endpoint**: `/metrics` on port 5000
- **Interval**: Every 30 seconds
- **Labels**: `release: prometheus-stack` (matches Prometheus selector)

**How it works**:
1. Prometheus Operator watches for ServiceMonitor resources
2. When found, it automatically configures Prometheus to scrape targets
3. Game backend exposes metrics at `http://game-backend:5000/metrics`

**📈 Metrics Available**: Request rates, response times, error rates, custom game metrics, Node.js heap memory, garbage collection stats.

**⚙️ Requirements**: Prometheus Operator (kube-prometheus-stack) must be installed first.

---

### 19. `prometheus-selector-patch.yaml`
**Purpose**: Updates Prometheus configuration to discover ServiceMonitors with label `release: prometheus-stack`

**Details**:
- Patches the Prometheus CRD to add `serviceMonitorSelector`
- Ensures Prometheus discovers the game-backend ServiceMonitor

**When to use**: If Prometheus isn't automatically discovering your ServiceMonitor, apply this patch.

---

### 20. `prometheus-stack-values.yaml`
**Purpose**: Helm values file for installing kube-prometheus-stack

**What it configures**:
- Prometheus server settings
- Grafana dashboards
- AlertManager rules
- ServiceMonitor selectors
- Storage persistence
- Resource limits

**Usage**: Used during Prometheus stack installation via Helm:
```bash
helm install prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f prometheus-stack-values.yaml
```

**📊 Includes**: Pre-configured dashboards for Kubernetes, nodes, pods, and custom game metrics.

---

### 21. `import-dashboard.sh`
**Purpose**: Script to import custom Grafana dashboards

**What it does**:
- Reads dashboard JSON files from `dashboard/` directory
- Imports them into Grafana via API
- Automatically configures data sources

**Usage**:
```bash
./import-dashboard.sh
```

**📁 Related**: Works with dashboard JSON files in `/Devops-harsh/dashboard/` directory.

---

## 🛠️ **Utility Scripts & Helper Files**

### 22. `deployment.sh`
**Purpose**: Automated deployment script for all Kubernetes resources

**What it does**:
1. Checks for `SMTP_PASSWORD` environment variable
2. Creates namespace and basic resources (ServiceAccounts, PVCs, ConfigMaps)
3. Applies all secrets (Docker Hub, SMTP, backend, AWS)
4. Deploys MongoDB, Redis, and game backend
5. Applies HPA configuration
6. Displays deployment status

**Usage**:
```bash
# Set SMTP password before running
export SMTP_PASSWORD="your-gmail-app-password"
./deployment.sh

# OR inline
SMTP_PASSWORD="your-password" ./deployment.sh
```

**🎯 Best Practice**: Use this script for consistent deployments. It ensures resources are created in the correct order.

**⚠️ Note**: The script applies MongoDB StatefulSet by default. Comment out lines 47-48 if using MongoDB Atlas.

---

### 23. `aws-auth-configmap.yaml`
**Purpose**: ConfigMap for AWS IAM authentication with EKS cluster

**Details**:
- **ConfigMap Name**: `aws-auth`
- **Namespace**: `kube-system`

**What it contains**:
- **mapRoles**: Maps IAM roles to Kubernetes RBAC
  - Node group role: `eks_cluster-node-group` → `system:nodes`
- **mapUsers**: Maps IAM users to Kubernetes users
  - IAM user: `devops-user` → `admin` with `system:masters` group

**When to use**:
- Grant AWS IAM users/roles access to the EKS cluster
- Allow worker nodes to join the cluster
- Typically managed by Terraform, but can be manually edited

**⚙️ Important**: Incorrect configuration can lock you out of the cluster!

---

### 24. `cluster-config.yml`
**Purpose**: Kind (Kubernetes in Docker) configuration for local testing

**Details**:
- Creates a local Kubernetes cluster with:
  - 1 control plane node
  - 2 worker nodes
- Port mapping: 30080 (host) → 30080 (cluster)

**Usage**:
```bash
kind create cluster --config cluster-config.yml
```

**📝 Use Case**: Local development and testing before deploying to EKS. Useful for testing Kubernetes manifests without AWS costs.

---

### 25. `test-pod.yaml` & `test-pvc.yaml`
**Purpose**: Test resources for validating storage and pod deployment

**test-pvc.yaml**:
- Creates a 1Gi PVC with `gp2` storage class
- Used to verify EBS CSI driver is working

**test-pod.yaml**:
- BusyBox container that mounts the test PVC
- Runs indefinitely for interactive testing

**Usage**:
```bash
# Create test resources
kubectl apply -f test-pvc.yaml
kubectl apply -f test-pod.yaml

# Verify PVC is bound
kubectl get pvc test-pvc -n game-app

# Test write/read
kubectl exec -it test-pod -n game-app -- sh
echo "test" > /data/test.txt
cat /data/test.txt

# Cleanup
kubectl delete pod test-pod -n game-app
kubectl delete pvc test-pvc -n game-app
```

**🔍 Troubleshooting**: If PVC stays in "Pending" state, check EBS CSI driver installation and IAM permissions.

---

## 📋 **Deployment Order & Best Practices**

### Recommended Deployment Sequence

**1. Prerequisites (One-time setup)**
```bash
# Install metrics server (for HPA)
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Install Prometheus stack (for monitoring)
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f prometheus-stack-values.yaml
```

**2. Core Infrastructure**
```bash
kubectl apply -f namespace.yml
kubectl apply -f serviceaccount-ebs.yaml
kubectl apply -f ebs-csi-controller-sa.yaml
```

**3. Storage**
```bash
kubectl apply -f uploads-pvc.yaml
```

**4. Configuration & Secrets**
```bash
kubectl apply -f configmap.yaml
kubectl apply -f dockerhub-secret.yaml
kubectl apply -f smtp-secret.yaml
kubectl apply -f backend-secret.yaml
kubectl apply -f aws-creds.yaml
```

**5. Data Services (Optional - using MongoDB Atlas instead)**
```bash
# Skip MongoDB if using Atlas
kubectl apply -f redis-service.yaml
kubectl apply -f redis-statefulset.yaml
```

**6. Application Deployment**
```bash
kubectl apply -f game-backend-deployment.yaml
kubectl apply -f game-backend-service.yaml

# Wait for deployment to be ready
kubectl rollout status deployment/game-backend -n game-app
```

**7. Autoscaling**
```bash
kubectl apply -f hpa.yaml
```

**8. Monitoring (Optional)**
```bash
kubectl apply -f game-backend-servicemonitor.yaml
```

**9. Cluster Autoscaler (Optional)**
```bash
# Only if you need node-level autoscaling
kubectl apply -f cluster-autoscaler-serviceaccount.yaml
kubectl apply -f cluster-autoscaler-rbac.yaml
kubectl apply -f cluster-autoscaler-deployment.yaml
```

---

### Quick Deploy (Automated)
```bash
# Use the deployment script for all-in-one deployment
export SMTP_PASSWORD="your-gmail-app-password"
./deployment.sh
```

---

## 🔧 **Common Operations**

### Update Docker Image
```bash
# Update to new version
kubectl set image deployment/game-backend game-backend=projectx2025/game-backend:v14 -n game-app

# Watch rollout status
kubectl rollout status deployment/game-backend -n game-app

# Rollback if needed
kubectl rollout undo deployment/game-backend -n game-app
```

### Scale Manually (Override HPA)
```bash
# Scale to specific replicas
kubectl scale deployment game-backend --replicas=5 -n game-app

# Re-enable HPA by reapplying
kubectl apply -f hpa.yaml
```

### View Logs
```bash
# All pods
kubectl logs -f deployment/game-backend -n game-app

# Specific pod
kubectl logs -f game-backend-xxxxx-yyy -n game-app

# Previous crashed pod
kubectl logs game-backend-xxxxx-yyy -n game-app --previous
```

### Debug Issues
```bash
# Check pod status
kubectl get pods -n game-app

# Describe pod for events
kubectl describe pod game-backend-xxxxx-yyy -n game-app

# Check HPA status
kubectl get hpa game-backend-hpa -n game-app

# Check metrics
kubectl top pods -n game-app
kubectl top nodes

# Interactive shell
kubectl exec -it game-backend-xxxxx-yyy -n game-app -- /bin/bash
```

---

## ⚠️ **Troubleshooting Guide**

### ImagePullBackOff
**Cause**: Docker Hub authentication failed  
**Fix**:
```bash
kubectl get secret dockerhub-secret -n game-app
kubectl apply -f dockerhub-secret.yaml
```

### CrashLoopBackOff
**Cause**: Application startup failure  
**Fix**:
```bash
kubectl logs game-backend-xxxxx-yyy -n game-app
# Check for missing environment variables or MongoDB connection issues
```

### PVC Pending
**Cause**: EBS CSI driver not configured  
**Fix**:
```bash
kubectl get pods -n kube-system | grep ebs-csi
kubectl apply -f ebs-csi-controller-sa.yaml
```

### HPA Not Scaling
**Cause**: Metrics server not installed  
**Fix**:
```bash
kubectl get deployment metrics-server -n kube-system
kubectl get hpa game-backend-hpa -n game-app
# Check if metrics are available
kubectl top pods -n game-app
```

### MongoDB Connection Failed
**Cause**: IP not whitelisted in MongoDB Atlas  
**Fix**:
- Get NAT Gateway public IP from AWS Console
- Add it to MongoDB Atlas Network Access
- Or use `0.0.0.0/0` for development (not recommended for production)

### Service Not Accessible
**Cause**: LoadBalancer provisioning or security groups  
**Fix**:
```bash
kubectl get svc game-backend -n game-app
# Wait for EXTERNAL-IP to be assigned (takes 2-3 minutes)
# Check AWS EC2 → Load Balancers for NLB status
```

---

## 🔒 **Security Best Practices**

1. **Secrets Management**
   - Never commit secrets to Git
   - Use AWS Secrets Manager or HashiCorp Vault for production
   - Rotate credentials regularly

2. **RBAC**
   - Use least privilege principle
   - Create service accounts for applications
   - Limit cluster-admin access

3. **Network Policies**
   - Implement network policies to restrict pod-to-pod communication
   - Use namespace isolation

4. **Resource Limits**
   - Always set resource requests and limits
   - Prevents single pod from consuming all resources

5. **Image Security**
   - Use specific image tags (not `:latest`)
   - Scan images for vulnerabilities
   - Use private registries with authentication

---

## 📊 **Monitoring & Alerting**

### Key Metrics to Monitor
- **Pod Metrics**: CPU, memory, restart count
- **HPA**: Current replicas, desired replicas, utilization
- **Node Metrics**: CPU, memory, disk usage
- **Application**: Request rate, error rate, response time
- **Database**: Connection pool, query latency

### Grafana Dashboards
- Node Exporter Dashboard (Kubernetes nodes)
- Kubernetes Pods Dashboard
- Custom Game Backend Dashboard (`/dashboard/game-backend-dashboard.json`)

### Alert Rules (Recommended)
- Pod restart count > 3 in 5 minutes
- Memory usage > 80%
- CPU throttling detected
- HPA at max replicas
- MongoDB connection errors

---

## 📚 **Additional Resources**

- **Kubernetes Official Docs**: https://kubernetes.io/docs/
- **EKS Best Practices**: https://aws.github.io/aws-eks-best-practices/
- **Prometheus Operator**: https://prometheus-operator.dev/
- **HPA Guide**: https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/

---

## 📝 **Summary**

This Kubernetes configuration provides:
- ✅ Production-ready game backend deployment
- ✅ Automated horizontal pod autoscaling (HPA)
- ✅ Persistent storage for uploads
- ✅ Redis caching layer
- ✅ MongoDB Atlas integration
- ✅ CloudFront CDN for assets
- ✅ Prometheus monitoring
- ✅ AWS GameLift integration
- ✅ Secure secrets management
- ✅ Health checks and probes

**Total Files**: 25 configuration files  
**Namespaces**: `game-app` (application), `kube-system` (infrastructure), `monitoring` (observability)  
**External Dependencies**: MongoDB Atlas, AWS GameLift, AWS S3/CloudFront, Docker Hub

---

**Document Created**: November 3, 2025  
**Last Updated**: November 3, 2025  
**Version**: 1.0  
**Maintained By**: DevOps Team

---
