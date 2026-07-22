variable "region" {
  description = "AWS region where this WAF is deployed"
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name — used for naming and tags"
  type        = string
}

variable "waf_rate_limit" {
  description = <<-EOT
    Max requests per IP per 5-minute window before the IP is blocked.
    Tune based on expected player traffic:
      - Normal:      1000
      - High-traffic: 3000-5000
  EOT
  type        = number
  default     = 1000
}

variable "enable_waf_association" {
  description = <<-EOT
    Set to true AFTER Phase 4 (ALB is live) to attach the WAF to the game-backend ALB.
    Run: terraform apply -var="enable_waf_association=true"
  EOT
  type        = bool
  default     = false
}
