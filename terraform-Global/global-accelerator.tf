# AWS Global Accelerator for multi-region game backend distribution
resource "aws_globalaccelerator_accelerator" "game_backend" {
  name            = "game-backend-global-accelerator"
  ip_address_type = "IPV4"
  enabled         = true

  attributes {
    flow_logs_enabled   = true
    flow_logs_s3_bucket = aws_s3_bucket.global_accelerator_logs.bucket
    flow_logs_s3_prefix = "flow-logs/"
  }

  tags = {
    Name        = "game-backend-global-accelerator"
    Environment = "production"
    Project     = "game-backend"
  }
}

# S3 bucket for Global Accelerator flow logs
resource "aws_s3_bucket" "global_accelerator_logs" {
  bucket        = "game-backend-global-accelerator-logs-${random_string.bucket_suffix.result}"
  force_destroy = true

  tags = {
    Name        = "game-backend-global-accelerator-logs"
    Environment = "production"
    Project     = "game-backend"
  }
}

resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

# S3 bucket versioning
resource "aws_s3_bucket_versioning" "global_accelerator_logs" {
  bucket = aws_s3_bucket.global_accelerator_logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 bucket server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "global_accelerator_logs" {
  bucket = aws_s3_bucket.global_accelerator_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 bucket public access block
resource "aws_s3_bucket_public_access_block" "global_accelerator_logs" {
  bucket = aws_s3_bucket.global_accelerator_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Listener for HTTP traffic
resource "aws_globalaccelerator_listener" "game_backend_http" {
  accelerator_arn = aws_globalaccelerator_accelerator.game_backend.id
  protocol        = "TCP"

  port_range {
    from_port = 80
    to_port   = 80
  }
}

# Listener for HTTPS traffic
resource "aws_globalaccelerator_listener" "game_backend_https" {
  accelerator_arn = aws_globalaccelerator_accelerator.game_backend.id
  protocol        = "TCP"

  port_range {
    from_port = 443
    to_port   = 443
  }
}

# Endpoint group for India region (created only if lb_arn_india is set)
resource "aws_globalaccelerator_endpoint_group" "india" {
  count                  = var.lb_arn_india != "" ? 1 : 0
  listener_arn           = aws_globalaccelerator_listener.game_backend_http.id
  endpoint_group_region  = "ap-south-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_india
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# Endpoint group for Frankfurt region
resource "aws_globalaccelerator_endpoint_group" "frankfurt" {
  count                  = var.lb_arn_frankfurt != "" ? 1 : 0
  listener_arn           = aws_globalaccelerator_listener.game_backend_http.id
  endpoint_group_region  = "eu-central-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_frankfurt
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# Endpoint group for N. Virginia region
resource "aws_globalaccelerator_endpoint_group" "n_virginia" {
  count                  = var.lb_arn_n_virginia != "" ? 1 : 0
  listener_arn           = aws_globalaccelerator_listener.game_backend_http.id
  endpoint_group_region  = "us-east-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_n_virginia
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# Endpoint group for Seoul region
resource "aws_globalaccelerator_endpoint_group" "seoul" {
  count                  = var.lb_arn_seoul != "" ? 1 : 0
  listener_arn           = aws_globalaccelerator_listener.game_backend_http.id
  endpoint_group_region  = "ap-northeast-2"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_seoul
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# Endpoint group for Singapore region
resource "aws_globalaccelerator_endpoint_group" "singapore" {
  count                  = var.lb_arn_singapore != "" ? 1 : 0
  listener_arn           = aws_globalaccelerator_listener.game_backend_http.id
  endpoint_group_region  = "ap-southeast-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_singapore
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# Endpoint group for California region (us-west-1)
resource "aws_globalaccelerator_endpoint_group" "california" {
  count                  = var.lb_arn_california != "" ? 1 : 0
  listener_arn           = aws_globalaccelerator_listener.game_backend_http.id
  endpoint_group_region  = "us-west-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_california
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# HTTPS endpoint groups (TCP :443 → regional ALB :443; TLS terminates at ALB)
resource "aws_globalaccelerator_endpoint_group" "india_https" {
  count                 = var.lb_arn_india != "" ? 1 : 0
  listener_arn          = aws_globalaccelerator_listener.game_backend_https.id
  endpoint_group_region = "ap-south-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_india
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

resource "aws_globalaccelerator_endpoint_group" "frankfurt_https" {
  count                 = var.lb_arn_frankfurt != "" ? 1 : 0
  listener_arn          = aws_globalaccelerator_listener.game_backend_https.id
  endpoint_group_region = "eu-central-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_frankfurt
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

resource "aws_globalaccelerator_endpoint_group" "n_virginia_https" {
  count                 = var.lb_arn_n_virginia != "" ? 1 : 0
  listener_arn          = aws_globalaccelerator_listener.game_backend_https.id
  endpoint_group_region = "us-east-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_n_virginia
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

resource "aws_globalaccelerator_endpoint_group" "seoul_https" {
  count                 = var.lb_arn_seoul != "" ? 1 : 0
  listener_arn          = aws_globalaccelerator_listener.game_backend_https.id
  endpoint_group_region = "ap-northeast-2"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_seoul
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

resource "aws_globalaccelerator_endpoint_group" "singapore_https" {
  count                 = var.lb_arn_singapore != "" ? 1 : 0
  listener_arn          = aws_globalaccelerator_listener.game_backend_https.id
  endpoint_group_region = "ap-southeast-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_singapore
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

resource "aws_globalaccelerator_endpoint_group" "california_https" {
  count                 = var.lb_arn_california != "" ? 1 : 0
  listener_arn          = aws_globalaccelerator_listener.game_backend_https.id
  endpoint_group_region = "us-west-1"

  endpoint_configuration {
    endpoint_id                    = var.lb_arn_california
    weight                         = 100
    client_ip_preservation_enabled = true
  }

  health_check_path             = "/api/health"
  health_check_protocol         = "HTTP"
  health_check_port             = 80
  health_check_interval_seconds = 30
  threshold_count               = 3
}

# Additional AWS providers for each region
provider "aws" {
  alias  = "india"
  region = "ap-south-1"
}

provider "aws" {
  alias  = "frankfurt"
  region = "eu-central-1"
}

provider "aws" {
  alias  = "n_virginia"
  region = "us-east-1"
}

provider "aws" {
  alias  = "seoul"
  region = "ap-northeast-2"
}

provider "aws" {
  alias  = "singapore"
  region = "ap-southeast-1"
}

provider "aws" {
  alias  = "california"
  region = "us-west-1"
} 