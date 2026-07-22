# ============================================================================
# VPC Flow Logs — eu-central-1
# Captures all accepted/rejected traffic at the VPC network interface level.
# Useful for: post-breach forensics, security group audits, GuardDuty input.
# Cost: ~$1–5/month (S3 storage at $0.023/GB, flow log delivery free)
# ============================================================================

data "aws_caller_identity" "current" {}

# ----------------------------------------------------------------------------
# S3 bucket for VPC flow logs
# ----------------------------------------------------------------------------
resource "aws_s3_bucket" "vpc_flow_logs" {
  bucket        = "vpc-flow-logs-${var.region}-${data.aws_caller_identity.current.account_id}"
  force_destroy = true

  tags = {
    Name        = "vpc-flow-logs-${var.region}"
    Environment = "production"
    ManagedBy   = "terraform"
    Region      = var.region
  }
}

resource "aws_s3_bucket_versioning" "vpc_flow_logs" {
  bucket = aws_s3_bucket.vpc_flow_logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "vpc_flow_logs" {
  bucket = aws_s3_bucket.vpc_flow_logs.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "vpc_flow_logs" {
  bucket                  = aws_s3_bucket.vpc_flow_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Retain logs for 90 days then expire (cost control)
resource "aws_s3_bucket_lifecycle_configuration" "vpc_flow_logs" {
  bucket = aws_s3_bucket.vpc_flow_logs.id
  rule {
    id     = "expire-flow-logs"
    status = "Enabled"
    expiration {
      days = 90
    }
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# Bucket policy — allows VPC Flow Logs service to deliver logs
resource "aws_s3_bucket_policy" "vpc_flow_logs" {
  bucket = aws_s3_bucket.vpc_flow_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSLogDeliveryWrite"
        Effect = "Allow"
        Principal = {
          Service = "delivery.logs.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.vpc_flow_logs.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl"      = "bucket-owner-full-control"
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      },
      {
        Sid    = "AWSLogDeliveryAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "delivery.logs.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.vpc_flow_logs.arn
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.vpc_flow_logs]
}

# ----------------------------------------------------------------------------
# VPC Flow Log — captures ACCEPT + REJECT on all ENIs in the VPC
# ----------------------------------------------------------------------------
resource "aws_flow_log" "vpc" {
  vpc_id               = aws_vpc.vpc_eu_central_1.id
  traffic_type         = "ALL"
  iam_role_arn         = null
  log_destination      = aws_s3_bucket.vpc_flow_logs.arn
  log_destination_type = "s3"

  log_format = "$${version} $${account-id} $${interface-id} $${srcaddr} $${dstaddr} $${srcport} $${dstport} $${protocol} $${packets} $${bytes} $${start} $${end} $${action} $${log-status} $${vpc-id} $${subnet-id} $${instance-id} $${tcp-flags} $${type} $${pkt-srcaddr} $${pkt-dstaddr}"

  tags = {
    Name        = "vpc-flow-log-${var.region}"
    Environment = "production"
    ManagedBy   = "terraform"
    Region      = var.region
  }

  depends_on = [aws_s3_bucket_policy.vpc_flow_logs]
}

output "vpc_flow_log_bucket" {
  description = "S3 bucket storing VPC flow logs for this region"
  value       = aws_s3_bucket.vpc_flow_logs.bucket
}

output "vpc_flow_log_id" {
  description = "VPC Flow Log resource ID for this region"
  value       = aws_flow_log.vpc.id
}
