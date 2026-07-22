# Upstash Redis (production)

Redis is hosted on **Upstash** (global SaaS), like **MongoDB Atlas** — not in-cluster Redis and not AWS ElastiCache.

## Credentials

From [Upstash console](https://console.upstash.com/) → your database → **REST API**:

| Env var | Secrets Manager (`game-backend/upstash`) |
|---------|----------------------------------------|
| `UPSTASH_REDIS_REST_URL` | `rest_url` |
| `UPSTASH_REDIS_REST_TOKEN` | `rest_token` |

Use the **same** secret JSON in **every** AWS region where you run EKS.

## AWS Secrets Manager

```json
{
  "rest_url": "https://your-database.upstash.io",
  "rest_token": "your_rest_token_here"
}
```

Create/update per region:

```bash
cd Devops-harsh/secrets-migration
export REGION=ap-south-1
export UPSTASH_SECRET_JSON='{"rest_url":"https://...","rest_token":"..."}'
./01-create-secrets-in-aws.sh
```

## Application

`config/upstashRedis.js` builds `rediss://default:<token>@<host>:6379` for the existing `redis` / `ioredis` clients.

## K8s

- ExternalSecret: `upstash-secret-eso` → `upstash-secret`
- Deployment env: `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`
- No `redis-0` pod

## Security

Never commit REST tokens to git. Store only in Secrets Manager and local `.env` (gitignored).
