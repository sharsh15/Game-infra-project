# ============================================================================
# ALB lockdown: allow ingress only from Global Accelerator
# ============================================================================
# GA creates a VPC security group (name: GlobalAccelerator). Traffic from GA
# enters via ENIs in that group. Direct internet access to the ALB hostname
# is blocked by removing 0.0.0.0/0 and allowing only this source group.
#
# Requires: game-backend Ingress / ALB must exist (Phase 4+).
# Note: ALB Controller may re-add 0.0.0.0/0 on ingress reconcile — re-apply
# this module or revoke public rules if that happens.
#
# TEARDOWN (before kubectl delete ingress — prevents stuck Terminating ingress):
#   cd terraform-Frankfurt
#   terraform apply -var="enable_alb_ga_lockdown=false" \
#     -var="enable_waf_association=true" -auto-approve
#   Then: kubectl delete -f game-backend-ingress-alb.yaml
# If ingress still stuck after ~5 min: kubectl patch ingress game-backend-ingress
#   -n game-app -p '{"metadata":{"finalizers":[]}}' --type=merge
# ============================================================================

variable "enable_alb_ga_lockdown" {
  description = "Restrict game-backend ALB to Global Accelerator security group only"
  type        = bool
  default     = false
}

data "aws_security_group" "global_accelerator" {
  count = var.enable_alb_ga_lockdown ? 1 : 0

  filter {
    name   = "group-name"
    values = ["GlobalAccelerator"]
  }
  filter {
    name   = "vpc-id"
    values = [aws_vpc.vpc_eu_central_1.id]
  }
}

data "aws_lb" "game_backend" {
  count = var.enable_alb_ga_lockdown ? 1 : 0

  tags = {
    "ingress.k8s.aws/stack" = "game-backend-group"
  }
}

data "aws_security_group" "game_backend_alb_member" {
  for_each = var.enable_alb_ga_lockdown ? toset(data.aws_lb.game_backend[0].security_groups) : toset([])

  id = each.value
}

locals {
  game_backend_alb_ingress_sg_id = var.enable_alb_ga_lockdown ? one([
    for sg in data.aws_security_group.game_backend_alb_member :
    sg.id if startswith(sg.name, "k8s-gamebackendgroup")
  ]) : null
}

resource "aws_security_group_rule" "alb_from_ga_http" {
  count = var.enable_alb_ga_lockdown ? 1 : 0

  type                     = "ingress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = local.game_backend_alb_ingress_sg_id
  source_security_group_id = data.aws_security_group.global_accelerator[0].id
  description              = "Global Accelerator HTTP"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "alb_from_ga_https" {
  count = var.enable_alb_ga_lockdown ? 1 : 0

  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = local.game_backend_alb_ingress_sg_id
  source_security_group_id = data.aws_security_group.global_accelerator[0].id
  description              = "Global Accelerator HTTPS"

  lifecycle {
    create_before_destroy = true
  }
}

output "alb_ga_lockdown_sg_id" {
  description = "ALB security group locked to Global Accelerator (empty if disabled)"
  value       = var.enable_alb_ga_lockdown ? local.game_backend_alb_ingress_sg_id : ""
}

output "alb_ga_lockdown_status" {
  description = "Whether ALB GA-only lockdown is managed by Terraform"
  value       = var.enable_alb_ga_lockdown ? "ENABLED" : "DISABLED"
}
