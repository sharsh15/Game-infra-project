# 🔐 **ZERO-DOWNTIME SECRETS MIGRATION GUIDE**

## Overview

This guide migrates your secrets from Kubernetes YAML files to AWS Secrets Manager **WITHOUT breaking your running deployment**.

**Strategy:**
1. Keep existing secrets working (no disruption)
2. Create new secrets in AWS Secrets Manager
3. Deploy External Secrets Operator
4. Create parallel secrets synced from AWS
5. Test thoroughly
6. Switch to new secrets
7. Rotate credentials
8. Clean up old secrets

**Timeline:** 2-4 hours per region  
**Downtime:** ZERO (if followed correctly)

---

## ⚠️ **IMPORTANT SAFETY NOTES**

1. **DO NOT** delete existing secrets until migration is complete and tested
2. **DO NOT** rotate credentials until you're fully switched to AWS Secrets Manager
3. **ALWAYS** test in one region first (India) before rolling out to others
4. **KEEP** a backup of your current secret YAML files
5. **VERIFY** each step before proceeding to the next

---

## 📋 **PREREQUISITES**

- [ ] AWS CLI configured with admin access
- [ ] kubectl configured for your EKS cluster
- [ ] Helm 3.x installed
- [ ] Terraform installed (for IAM role creation)
- [ ] Backup of current secret files

---

## 🚀 **PHASE 1: Create Secrets in AWS Secrets Manager**

### Step 1.1: Backup Current Secrets

```bash
cd ./k8s

# Backup current secrets
cp backend-secret.yaml backend-secret.yaml.backup
cp configmap.yaml configmap.yaml.backup
cp aws-creds.yaml aws-creds.yaml.backup
cp smtp-secret.yaml smtp-secret.yaml.backup

echo "✅ Secrets backed up"
```

### Step 1.2: Create Secrets in AWS Secrets Manager

```bash
cd ./secrets-migration

# Make script executable
chmod +x 01-create-secrets-in-aws.sh

# Run the script (edit REGION variable first!)
# Edit the script and set REGION="ap-south-1" or your target region
./01-create-secrets-in-aws.sh
```

**Expected Output:**
```
🔐 Creating secrets in AWS Secrets Manager (Region: ap-south-1)
==============================================================

⚠️  IMPORTANT: This does NOT affect your running deployment yet!

1️⃣  Creating MongoDB secret...
2️⃣  Creating Redis secret...
3️⃣  Creating AWS credentials secret...
4️⃣  Creating Firebase secret...
5️⃣  Creating CloudFront secret...
6️⃣  Creating SMTP secret...

✅ All secrets created in AWS Secrets Manager!
```

### Step 1.3: Verify Secrets Were Created

```bash
aws secretsmanager list-secrets \
  --region ap-south-1 \
  --query 'SecretList[?starts_with(Name, `game-backend/`)].Name' \
  --output table
```

**Expected Output:**
```
-----------------------------------
|         ListSecrets            |
+--------------------------------+
|  game-backend/mongodb          |
|  game-backend/redis            |
|  game-backend/aws-credentials  |
|  game-backend/firebase         |
|  game-backend/cloudfront       |
|  game-backend/smtp             |
+--------------------------------+
```

**✅ Checkpoint:** Your running deployment is STILL using old secrets (unchanged)

---

## 🚀 **PHASE 2: Configure IAM Permissions**

### Step 2.1: Add IAM Policy to Terraform

```bash
cd ./terraform-India

# Copy the IAM policy file
cp ../secrets-migration/02-external-secrets-iam.tf ./external-secrets-iam.tf

# Review the file
cat external-secrets-iam.tf
```

### Step 2.2: Apply Terraform Changes

```bash
# Initialize (if needed)
terraform init

# Plan the changes
terraform plan -out=tfplan

# Review the plan (should show 3 new resources: policy, role, attachment)
# Look for: + aws_iam_policy.external_secrets_policy
#           + aws_iam_role.external_secrets_role
#           + aws_iam_role_policy_attachment.external_secrets_attach

# Apply if everything looks good
terraform apply tfplan

# Save the IAM Role ARN (you'll need this!)
terraform output external_secrets_role_arn
```

**Save this ARN - you'll need it in the next steps!**
Example: `arn:aws:iam::YOUR_AWS_ACCOUNT_ID:role/ExternalSecretsRole-ap-south-1`

**✅ Checkpoint:** IAM role created, but not used yet. No impact on running deployment.

---

## 🚀 **PHASE 3: Install External Secrets Operator**

### Step 3.1: Install External Secrets Operator

```bash
cd ./secrets-migration

# Make script executable
chmod +x 03-install-external-secrets.sh

# Run installation
./03-install-external-secrets.sh
```

**Expected Output:**
```
🔧 Installing External Secrets Operator
========================================

1️⃣  Adding External Secrets Helm repository...
2️⃣  Installing External Secrets Operator...
⏳ Waiting for External Secrets Operator to be ready...

✅ External Secrets Operator installed successfully!
```

### Step 3.2: Verify Installation

```bash
# Check External Secrets pods
kubectl get pods -n external-secrets

# Should show:
# NAME                                                READY   STATUS    RESTARTS   AGE
# external-secrets-6f8c7d4b5d-xxxxx                  1/1     Running   0          2m
# external-secrets-cert-controller-xxxxx             1/1     Running   0          2m
# external-secrets-webhook-xxxxx                     1/1     Running   0          2m

# Check CRDs (Custom Resource Definitions)
kubectl get crd | grep external-secrets

# Should show:
# clustersecretstores.external-secrets.io
# externalsecrets.external-secrets.io
# secretstores.external-secrets.io
```

**✅ Checkpoint:** External Secrets Operator installed, but not configured yet. No secrets created.

---

## 🚀 **PHASE 4: Configure Secret Synchronization**

### Step 4.1: Update SecretStore with IAM Role ARN

```bash
cd ./secrets-migration

# Edit the SecretStore file
nano 04-secretstore.yaml

# Replace BOTH occurrences of:
#   arn:aws:iam::YOUR_AWS_ACCOUNT_ID:role/ExternalSecretsRole-ap-south-1
# with your actual IAM Role ARN from Step 2.2
```

### Step 4.2: Apply SecretStore Configuration

```bash
# Apply the SecretStore
kubectl apply -f 04-secretstore.yaml

# Verify SecretStore is ready
kubectl get secretstore -n game-app

# Should show:
# NAME                  AGE   STATUS   READY
# aws-secretsmanager    10s   Valid    True
```

**✅ Checkpoint:** SecretStore configured, ready to sync secrets

---

## 🚀 **PHASE 5: Create External Secrets (Parallel Deployment)**

### Step 5.1: Deploy ExternalSecret Resources

```bash
# Apply all ExternalSecret definitions
kubectl apply -f 05-external-secrets.yaml

# Wait a moment for secrets to be created
sleep 10
```

### Step 5.2: Verify New Secrets Were Created

```bash
# List all secrets in game-app namespace
kubectl get secrets -n game-app

# Should now see NEW secrets:
# mongodb-secret              Opaque   1      1m
# redis-secret                Opaque   4      1m
# aws-credentials-new         Opaque   7      1m
# firebase-secret             Opaque   11     1m
# cloudfront-secret           Opaque   3      1m
# smtp-credentials-new        Opaque   6      1m

# AND your OLD secrets still exist:
# game-backend-secret         Opaque   50     30d
# aws-credentials             Opaque   4      30d
# smtp-credentials            Opaque   1      30d
```

### Step 5.3: Verify Secret Contents

```bash
# Test MongoDB secret
kubectl get secret mongodb-secret -n game-app -o jsonpath='{.data.MONGODB_URI}' | base64 -d
# Should show your MongoDB connection string

# Test Redis secret
kubectl get secret redis-secret -n game-app -o jsonpath='{.data.REDIS_PASSWORD}' | base64 -d
# Should show: MySecurePassword132

# Test AWS credentials
kubectl get secret aws-credentials-new -n game-app -o jsonpath='{.data.AWS_ACCESS_KEY_ID}' | base64 -d
# Should show your AWS access key
```

**✅ Checkpoint:** New secrets created from AWS Secrets Manager. Old secrets still active and in use.

---

## 🚀 **PHASE 6: Test with Single Pod (Canary Deployment)**

### Step 6.1: Create Test Deployment

Create a test deployment that uses the NEW secrets:

```bash
cat > test-deployment-new-secrets.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: game-backend-test
  namespace: game-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: game-backend-test
  template:
    metadata:
      labels:
        app: game-backend-test
    spec:
      nodeSelector:
        role: general
      imagePullSecrets:
      - name: dockerhub-secret
      containers:
      - name: game-backend
        image: projectx2025/game-backend:v23-service.js-change
        ports:
        - containerPort: 5000
        env:
        # MongoDB from NEW secret
        - name: MONGODB_URI
          valueFrom:
            secretKeyRef:
              name: mongodb-secret
              key: MONGODB_URI
        # Redis from NEW secret
        - name: REDIS_HOST
          valueFrom:
            secretKeyRef:
              name: redis-secret
              key: REDIS_HOST
        - name: REDIS_PASSWORD
          valueFrom:
            secretKeyRef:
              name: redis-secret
              key: REDIS_PASSWORD
        # AWS from NEW secret
        - name: AWS_ACCESS_KEY_ID
          valueFrom:
            secretKeyRef:
              name: aws-credentials-new
              key: AWS_ACCESS_KEY_ID
        - name: AWS_SECRET_ACCESS_KEY
          valueFrom:
            secretKeyRef:
              name: aws-credentials-new
              key: AWS_SECRET_ACCESS_KEY
        resources:
          requests:
            cpu: 250m
            memory: 512Mi
          limits:
            cpu: 1
            memory: 2Gi
EOF

kubectl apply -f test-deployment-new-secrets.yaml
```

### Step 6.2: Verify Test Pod Works

```bash
# Wait for pod to be ready
kubectl wait --for=condition=ready pod \
  -l app=game-backend-test \
  -n game-app \
  --timeout=120s

# Check pod logs
kubectl logs -n game-app -l app=game-backend-test --tail=50

# Should see:
# ✅ Server is running on port 5000
# MongoDB connected
# Redis connected

# Test health endpoint
kubectl exec -n game-app deployment/game-backend-test -- \
  curl -s http://localhost:5000/api/health

# Should return: {"status":"ok","mongodb":"connected","redis":"connected"}
```

**If this works, your new secrets are correctly configured!**

### Step 6.3: Delete Test Deployment

```bash
kubectl delete deployment game-backend-test -n game-app
```

**✅ Checkpoint:** New secrets tested and working. Main deployment still using old secrets.

---

## 🚀 **PHASE 7: Update Main Deployment (Switchover)**

### Step 7.1: Backup Current Deployment

```bash
cd ./k8s

# Backup current deployment
kubectl get deployment game-backend -n game-app -o yaml > game-backend-deployment-backup.yaml
```

### Step 7.2: Update Deployment to Use New Secrets

**⚠️ CRITICAL DECISION POINT:**

You have TWO options:

**Option A: Rolling Update (Recommended - Zero Downtime)**
- Updates pods one at a time
- Old pods keep running until new ones are healthy
- Automatic rollback if health checks fail

**Option B: Recreate (Faster but brief downtime)**
- Stops all old pods first
- Creates all new pods
- ~30 seconds of downtime

**I recommend Option A (Rolling Update) for production.**

Update your `game-backend-deployment.yaml`:

```yaml
# Edit only the env sections to point to new secrets
# Example changes:

# OLD:
- name: MONGODB_URI
  valueFrom:
    secretKeyRef:
      name: game-backend-secret
      key: MONGODB_URI

# NEW:
- name: MONGODB_URI
  valueFrom:
    secretKeyRef:
      name: mongodb-secret  # ← Changed
      key: MONGODB_URI

# Repeat for all secrets:
# - mongodb-secret (MONGODB_URI)
# - redis-secret (REDIS_HOST, REDIS_PASSWORD, REDIS_URL)
# - aws-credentials-new (AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, etc.)
# - firebase-secret (all firebase_* keys)
# - cloudfront-secret (CLOUDFRONT_*)
# - smtp-credentials-new (EMAIL_USER, SMTP_PASSWORD, etc.)
```

### Step 7.3: Apply Updated Deployment

```bash
# Apply the updated deployment
kubectl apply -f game-backend-deployment.yaml

# Watch the rollout
kubectl rollout status deployment/game-backend -n game-app -w

# Should show:
# Waiting for deployment "game-backend" rollout to finish: 1 out of 2 new replicas have been updated...
# Waiting for deployment "game-backend" rollout to finish: 1 old replicas are pending termination...
# deployment "game-backend" successfully rolled out
```

### Step 7.4: Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n game-app -l app=game-backend

# Check logs
kubectl logs -n game-app -l app=game-backend --tail=20

# Test health endpoint
BACKEND_URL=$(kubectl get svc game-backend -n game-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl http://$BACKEND_URL/api/health

# Should return: {"status":"ok",...}
```

**If anything goes wrong:**

```bash
# Rollback immediately
kubectl rollout undo deployment/game-backend -n game-app

# Verify rollback
kubectl rollout status deployment/game-backend -n game-app
```

**✅ Checkpoint:** Main deployment now using secrets from AWS Secrets Manager!

---

## 🚀 **PHASE 8: Rotate Credentials (Security Hardening)**

**NOW** that you're using AWS Secrets Manager, it's safe to rotate credentials:

### Step 8.1: Rotate AWS IAM Keys

```bash
# 1. Create NEW IAM access keys in AWS Console or CLI
aws iam create-access-key --user-name your-game-user

# 2. Update secret in AWS Secrets Manager
aws secretsmanager update-secret \
  --secret-id game-backend/aws-credentials \
  --secret-string '{
    "access_key_id":"NEW_ACCESS_KEY_HERE",
    "secret_access_key":"NEW_SECRET_KEY_HERE",
    "gamelift_fleet_id":"fleet-40a3a243-fe07-45e7-9714-b1519163ad12",
    ...
  }' \
  --region ap-south-1

# 3. Wait for External Secrets to sync (up to 1 hour, or force refresh)
kubectl annotate externalsecret aws-credentials-eso \
  -n game-app \
  force-sync=$(date +%s) \
  --overwrite

# 4. Restart pods to pick up new secret
kubectl rollout restart deployment/game-backend -n game-app

# 5. Delete OLD AWS access keys
aws iam delete-access-key --access-key-id OLD_ACCESS_KEY --user-name your-game-user
```

### Step 8.2: Rotate Redis Password

```bash
# 1. Update Redis StatefulSet with new password
# Edit redis-statefulset.yaml and change password

# 2. Update secret in AWS Secrets Manager
aws secretsmanager update-secret \
  --secret-id game-backend/redis \
  --secret-string '{
    "host":"redis-service",
    "port":"6379",
    "password":"NEW_STRONG_PASSWORD_HERE_32_CHARS_MINIMUM",
    "url":"redis://:NEW_STRONG_PASSWORD_HERE_32_CHARS_MINIMUM@redis-service:6379"
  }' \
  --region ap-south-1

# 3. Force refresh External Secret
kubectl annotate externalsecret redis-secret-eso -n game-app force-sync=$(date +%s) --overwrite

# 4. Apply updated Redis StatefulSet
kubectl apply -f redis-statefulset.yaml

# 5. Restart backend pods
kubectl rollout restart deployment/game-backend -n game-app
```

### Step 8.3: Rotate MongoDB Password

```bash
# 1. Change password in MongoDB Atlas console
# 2. Update connection string in AWS Secrets Manager
aws secretsmanager update-secret \
  --secret-id game-backend/mongodb \
  --secret-string '{"uri":"mongodb+srv://username:NEW_PASSWORD@cluster0..."}' \
  --region ap-south-1

# 3. Force refresh and restart
kubectl annotate externalsecret mongodb-secret-eso -n game-app force-sync=$(date +%s) --overwrite
kubectl rollout restart deployment/game-backend -n game-app
```

**✅ Checkpoint:** All credentials rotated. Old exposed credentials no longer valid.

---

## 🚀 **PHASE 9: Clean Up Old Secrets**

### Step 9.1: Verify Everything Works

Run these tests for at least 24 hours before deleting old secrets:

```bash
# Monitor application logs
kubectl logs -n game-app -l app=game-backend -f

# Check error rates in Grafana
# Access your Grafana dashboard and verify no errors

# Monitor HPA scaling
kubectl get hpa -n game-app -w

# Run load test
hey -c 100 -z 5m http://YOUR_BACKEND_URL/api/health
```

### Step 9.2: Delete Old Secret Files from Git

```bash
cd ./k8s

# DO NOT delete the files yet - we'll remove from Git history first

# Add to .gitignore
cat >> .gitignore <<EOF
# Secrets should never be in version control
*-secret.yaml
backend-secret.yaml
aws-creds.yaml
smtp-secret.yaml
*.backup
EOF

# Commit .gitignore
git add .gitignore
git commit -m "Add secrets to .gitignore"
```

### Step 9.3: Remove Secrets from Git History

```bash
# Install BFG Repo-Cleaner
# Download from: https://rtyley.github.io/bfg-repo-cleaner/
# Or use: brew install bfg (Mac) or apt install bfg (Ubuntu)

# Clone a fresh copy of your repo
cd /tmp
git clone --mirror https://github.com/YOUR_ORG/YOUR_REPO.git

# Remove secret files from history
bfg --delete-files backend-secret.yaml YOUR_REPO.git
bfg --delete-files aws-creds.yaml YOUR_REPO.git
bfg --delete-files smtp-secret.yaml YOUR_REPO.git
bfg --delete-files configmap.yaml YOUR_REPO.git  # Has MongoDB URI

# Clean up
cd YOUR_REPO.git
git reflog expire --expire=now --all && git gc --prune=now --aggressive

# Force push (⚠️ WARNING: This rewrites history!)
git push --force

# Notify your team to re-clone the repository
```

### Step 9.4: Delete Old Kubernetes Secrets

```bash
# Only do this after 100% confirming new secrets work!

kubectl delete secret game-backend-secret -n game-app
kubectl delete secret aws-credentials -n game-app  # Old one, keep aws-credentials-new
kubectl delete secret smtp-credentials -n game-app  # Old one, keep smtp-credentials-new
```

**✅ Checkpoint:** Migration complete! All secrets in AWS Secrets Manager, removed from Git.

---

## 📊 **VERIFICATION CHECKLIST**

After migration, verify:

- [ ] All pods are Running and healthy
- [ ] Health checks passing (`/api/health` returns 200)
- [ ] MongoDB connection working
- [ ] Redis connection working
- [ ] AWS GameLift API calls working
- [ ] Firebase authentication working
- [ ] CloudFront signed URLs working
- [ ] Email sending working
- [ ] HPA scaling working
- [ ] No errors in application logs
- [ ] Grafana dashboards showing green
- [ ] Load test passes with no errors

---

## 🔄 **ROLLBACK PLAN**

If something goes wrong at ANY step:

```bash
# Rollback deployment
kubectl rollout undo deployment/game-backend -n game-app

# Or restore from backup
kubectl apply -f game-backend-deployment-backup.yaml

# Verify rollback
kubectl rollout status deployment/game-backend -n game-app
kubectl get pods -n game-app

# Your old secrets are still there, so rollback will work!
```

---

## 📈 **REPEAT FOR OTHER REGIONS**

Once India region is working perfectly:

```bash
# For Frankfurt (eu-central-1)
cd ./terraform-Frankfurt
# Copy external-secrets-iam.tf
# Change region to eu-central-1
# terraform apply

# For N.Virginia (us-east-1)
cd ./terraform-N.Virginia
# Copy external-secrets-iam.tf
# Change region to us-east-1
# terraform apply

# For Seoul (ap-northeast-2)
cd ./terraform-Seoul
# Copy external-secrets-iam.tf
# Change region to ap-northeast-2
# terraform apply
```

Repeat all steps 1-9 for each region.

---

## 💰 **COST IMPACT**

```
AWS Secrets Manager:
- 6 secrets × $0.40/month = $2.40/month per region
- 10,000 API calls/month = FREE (within free tier)

Total per region: ~$2.40/month
Total for 4 regions: ~$9.60/month

This is SIGNIFICANTLY cheaper than the cost of a security breach!
```

---

## ✅ **SUCCESS CRITERIA**

You've successfully migrated when:

1. ✅ All secrets stored in AWS Secrets Manager
2. ✅ No secrets in Git repository or history
3. ✅ External Secrets Operator syncing correctly
4. ✅ All credentials rotated
5. ✅ Application running normally
6. ✅ All health checks passing
7. ✅ Load tests passing
8. ✅ Monitoring showing no errors
9. ✅ Team trained on new secret management process

---

## 📞 **NEED HELP?**

If you encounter issues during migration:

1. **DO NOT PANIC** - Your old secrets are still there
2. **ROLLBACK** using the rollback plan above
3. **CHECK LOGS:**
   ```bash
   kubectl logs -n external-secrets -l app.kubernetes.io/name=external-secrets
   kubectl describe externalsecret -n game-app
   kubectl get events -n game-app --sort-by='.lastTimestamp'
   ```
4. **VERIFY IAM PERMISSIONS:**
   ```bash
   # Check if ServiceAccount has IAM role annotation
   kubectl get sa external-secrets -n external-secrets -o yaml
   kubectl get sa external-secrets-sa -n game-app -o yaml
   ```

---

**Good luck with your migration! Take your time, test thoroughly, and you'll have a secure, production-ready secrets management system.**

