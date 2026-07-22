# ============================================================================
# Shared WAF Module — used by all 6 regional EKS deployments
# ============================================================================
# Rules (in priority order):
#   1. IP Reputation List   — botnets, Tor, scanners
#   2. Common Rule Set      — XSS, LFI, RFI, HTTP violations
#   3. SQLi Rule Set        — SQL injection
#   4. Known Bad Inputs     — Log4Shell, SSRF, Java exploits
#   5. Rate Limit per IP    — DDoS Layer 7 (var.waf_rate_limit req/5min)
#
# Client IP note:
#   Global Accelerator now has client_ip_preservation_enabled = true,
#   so WAF sees the real player IP — rate limiting and IP reputation work correctly.
# ============================================================================

resource "aws_wafv2_web_acl" "game_backend" {
  name        = "game-backend-waf-${var.region}"
  description = "WAF protecting the game-backend ALB in ${var.region}"
  scope       = "REGIONAL"

  default_action {
    allow {}
  }

  # -------------------------------------------------------------------------
  # Rule 1: IP Reputation List — botnets, Tor exit nodes, known scanners
  # -------------------------------------------------------------------------
  rule {
    name     = "AWSManagedRulesAmazonIpReputationList"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesAmazonIpReputationList"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "IpReputationList-${var.region}"
      sampled_requests_enabled   = true
    }
  }

  # -------------------------------------------------------------------------
  # Rule 2: Common Rule Set — XSS, LFI, RFI, HTTP protocol violations
  # -------------------------------------------------------------------------
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "CommonRuleSet-${var.region}"
      sampled_requests_enabled   = true
    }
  }

  # -------------------------------------------------------------------------
  # Rule 3: SQL Injection
  # -------------------------------------------------------------------------
  rule {
    name     = "AWSManagedRulesSQLiRuleSet"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesSQLiRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "SQLiRuleSet-${var.region}"
      sampled_requests_enabled   = true
    }
  }

  # -------------------------------------------------------------------------
  # Rule 4: Known Bad Inputs — Log4Shell, SSRF, Java deserialization
  # -------------------------------------------------------------------------
  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 4

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "KnownBadInputs-${var.region}"
      sampled_requests_enabled   = true
    }
  }

  # -------------------------------------------------------------------------
  # Rule 5: Rate Limiting — Layer 7 DDoS per real player IP
  # Works correctly because client_ip_preservation_enabled = true on Global Accelerator
  # -------------------------------------------------------------------------
  rule {
    name     = "RateLimitPerIP"
    priority = 5

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = var.waf_rate_limit
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimitPerIP-${var.region}"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "game-backend-waf-${var.region}"
    sampled_requests_enabled   = true
  }

  tags = {
    Name        = "game-backend-waf-${var.region}"
    Environment = "production"
    ManagedBy   = "terraform"
    Region      = var.region
    Cluster     = var.cluster_name
  }
}

# ============================================================================
# CloudWatch Log Group for WAF logs
# Name MUST start with "aws-waf-logs-"
# ============================================================================
resource "aws_cloudwatch_log_group" "waf" {
  name              = "aws-waf-logs-game-backend-${var.region}"
  retention_in_days = 30

  tags = {
    Name        = "aws-waf-logs-game-backend-${var.region}"
    Environment = "production"
    ManagedBy   = "terraform"
    Region      = var.region
  }
}

resource "aws_wafv2_web_acl_logging_configuration" "game_backend" {
  log_destination_configs = [aws_cloudwatch_log_group.waf.arn]
  resource_arn            = aws_wafv2_web_acl.game_backend.arn

  depends_on = [
    aws_cloudwatch_log_group.waf,
    aws_wafv2_web_acl.game_backend
  ]
}

# ============================================================================
# WAF Association — attaches to the game-backend ALB after Phase 4
# The ALB is created by the K8s ALB controller, not Terraform directly.
# Enable with: terraform apply -var="enable_waf_association=true"
# ============================================================================
data "aws_lb" "game_backend" {
  count = var.enable_waf_association ? 1 : 0

  tags = {
    "ingress.k8s.aws/stack" = "game-backend-group"
  }
}

resource "aws_wafv2_web_acl_association" "game_backend_alb" {
  count = var.enable_waf_association ? 1 : 0

  resource_arn = data.aws_lb.game_backend[0].arn
  web_acl_arn  = aws_wafv2_web_acl.game_backend.arn

  depends_on = [
    aws_wafv2_web_acl.game_backend,
    data.aws_lb.game_backend
  ]
}
