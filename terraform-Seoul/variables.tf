variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "eks_cluster_ap_northeast_2"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# ============================================================================
# WAF Variables
# ============================================================================

variable "enable_waf_association" {
  description = <<-EOT
    Set to true AFTER Phase 4 (ingress deployed and ALB is live) to attach
    the WAF Web ACL to the game-backend ALB.

    Workflow:
      Phase 1:   terraform apply                                  (WAF ACL created, no association)
      Phase 4:   kubectl apply -f game-backend-ingress-alb.yaml   (ALB created by K8s controller)
      Phase 4.5: terraform apply -var="enable_waf_association=true" (WAF attached to ALB)
  EOT
  type        = bool
  default     = false
}

variable "waf_rate_limit" {
  description = <<-EOT
    Maximum number of requests allowed from a single IP per 5-minute window.
    Requests exceeding this limit are blocked.
    Recommended values:
      - Development / testing : 2000
      - Production (normal)   : 1000
      - High-traffic game API : 3000-5000
  EOT
  type        = number
  default     = 1000
}
