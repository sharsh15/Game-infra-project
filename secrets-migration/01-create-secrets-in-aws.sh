#!/bin/bash
# =============================================================================
# PHASE 1: Create Secrets in AWS Secrets Manager (PLACEHOLDERS ONLY)
# =============================================================================
# Fill values locally — never commit real credentials.
set -euo pipefail

REGION="${REGION:-ap-south-1}"

echo "Creating placeholder secret shells in AWS Secrets Manager (Region: $REGION)"

aws secretsmanager create-secret \
  --name "game-backend/mongodb" \
  --description "MongoDB Atlas connection string" \
  --secret-string '{"uri":"mongodb+srv://USER:PASSWORD@YOUR_CLUSTER.mongodb.net/?retryWrites=true&w=majority"}' \
  --region "$REGION" \
  2>/dev/null || echo "game-backend/mongodb already exists"

aws secretsmanager create-secret \
  --name "game-backend/upstash" \
  --description "Upstash Redis REST credentials" \
  --secret-string '{"rest_url":"https://YOUR_DB.upstash.io","rest_token":"YOUR_UPSTASH_TOKEN"}' \
  --region "$REGION" \
  2>/dev/null || echo "game-backend/upstash already exists"

aws secretsmanager create-secret \
  --name "game-backend/aws-credentials" \
  --description "AWS credentials for GameLift, S3, CloudFront" \
  --secret-string '{
    "access_key_id":"AKIA_YOUR_ACCESS_KEY",
    "secret_access_key":"YOUR_SECRET_ACCESS_KEY",
    "gamelift_fleet_id":"fleet-YOUR_FLEET_ID",
    "gamelift_matchmaking_config_arn":"arn:aws:gamelift:REGION:YOUR_AWS_ACCOUNT_ID:matchmakingconfiguration/YOUR_CONFIG",
    "gamelift_matchmaking_ruleset_arn":"arn:aws:gamelift:REGION:YOUR_AWS_ACCOUNT_ID:matchmakingruleset/YOUR_RULESET",
    "gamelift_queue_name":"YOUR_QUEUE",
    "s3_bucket_name":"YOUR_ASSETS_BUCKET"
  }' \
  --region "$REGION" \
  2>/dev/null || echo "game-backend/aws-credentials already exists"

aws secretsmanager create-secret \
  --name "game-backend/firebase" \
  --description "Firebase service account credentials" \
  --secret-string '{
    "type":"service_account",
    "project_id":"YOUR_FIREBASE_PROJECT",
    "private_key_id":"YOUR_PRIVATE_KEY_ID",
    "private_key":"-----BEGIN PRIVATE KEY-----\\nYOUR_KEY\\n-----END PRIVATE KEY-----\\n",
    "client_email":"firebase-adminsdk@YOUR_PROJECT.iam.gserviceaccount.com",
    "client_id":"YOUR_CLIENT_ID",
    "auth_uri":"https://accounts.google.com/o/oauth2/auth",
    "token_uri":"https://oauth2.googleapis.com/token"
  }' \
  --region "$REGION" \
  2>/dev/null || echo "game-backend/firebase already exists"

aws secretsmanager create-secret \
  --name "game-backend/cloudfront" \
  --description "CloudFront distribution credentials" \
  --secret-string '{
    "domain":"YOUR_DISTRIBUTION.cloudfront.net",
    "key_pair_id":"YOUR_KEY_PAIR_ID",
    "private_key":"-----BEGIN RSA PRIVATE KEY-----\\nYOUR_KEY\\n-----END RSA PRIVATE KEY-----"
  }' \
  --region "$REGION" \
  2>/dev/null || echo "game-backend/cloudfront already exists"

aws secretsmanager create-secret \
  --name "game-backend/smtp" \
  --description "SMTP credentials for email" \
  --secret-string '{
    "host":"smtp.gmail.com",
    "port":"465",
    "secure":"true",
    "user":"YOUR_EMAIL@example.com",
    "password":"YOUR_APP_PASSWORD",
    "from_name":"Game Support"
  }' \
  --region "$REGION" \
  2>/dev/null || echo "game-backend/smtp already exists"

echo "Done. Replace placeholders with real secrets via Console or put-secret-value."
