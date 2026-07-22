output "web_acl_arn" {
  description = "ARN of the WAF Web ACL — use to manually associate with any ALB"
  value       = aws_wafv2_web_acl.game_backend.arn
}

output "web_acl_id" {
  description = "ID of the WAF Web ACL"
  value       = aws_wafv2_web_acl.game_backend.id
}

output "cloudwatch_log_group" {
  description = "CloudWatch Log Group name for WAF logs"
  value       = aws_cloudwatch_log_group.waf.name
}

output "association_status" {
  description = "Whether WAF is attached to the game-backend ALB"
  value       = var.enable_waf_association ? "ASSOCIATED" : "NOT_ASSOCIATED — run: terraform apply -var='enable_waf_association=true' after Phase 4"
}

output "dashboard_url" {
  description = "AWS Console WAF dashboard link"
  value       = "https://${var.region}.console.aws.amazon.com/wafv2/homev2/web-acls/${aws_wafv2_web_acl.game_backend.name}/${aws_wafv2_web_acl.game_backend.id}/overview?region=${var.region}"
}
