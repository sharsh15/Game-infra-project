# terraform-ECR

Manages the AWS ECR container registry — completely isolated from all regional EKS infrastructure.

## What this creates

- ECR repository `game-backend` in `ap-south-1` (primary)
- Scan-on-push enabled (every image scanned for vulnerabilities automatically)
- Lifecycle policy — keeps last 10 tagged images, removes untagged after 1 day
- Cross-region replication to: `us-east-1`, `eu-central-1`, `ap-northeast-2`, `ap-southeast-1`, `us-west-1`
- Repository policy allowing `jenkins-ci-user` (Jenkins) to push images

## Why separate from terraform-India

ECR replication is an **account-level** setting. Placing it in `terraform-India` would mean
a `terraform apply` for EKS infra changes could accidentally touch the registry config.
This folder is intentionally standalone — apply it once, leave it alone.

## Usage

```bash
# First time setup
terraform init
terraform plan
terraform apply

# Get ECR URL for Jenkinsfile / K8s manifests
terraform output ecr_repository_url
```

## Regions covered

| Region | ECR URL |
|---|---|
| India (primary — Jenkins pushes here) | `YOUR_AWS_ACCOUNT_ID.dkr.ecr.ap-south-1.amazonaws.com/game-backend` |
| N.Virginia (replica) | `YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/game-backend` |
| Frankfurt (replica) | `YOUR_AWS_ACCOUNT_ID.dkr.ecr.eu-central-1.amazonaws.com/game-backend` |
| Seoul (replica) | `YOUR_AWS_ACCOUNT_ID.dkr.ecr.ap-northeast-2.amazonaws.com/game-backend` |
| Singapore (replica) | `YOUR_AWS_ACCOUNT_ID.dkr.ecr.ap-southeast-1.amazonaws.com/game-backend` |
| California (replica) | `YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-west-1.amazonaws.com/game-backend` |
