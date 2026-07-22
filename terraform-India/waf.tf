module "waf" {
  source = "../terraform-modules/waf"

  region         = var.region
  cluster_name   = var.cluster_name
  waf_rate_limit = var.waf_rate_limit

  enable_waf_association = var.enable_waf_association
}

output "waf_web_acl_arn"        { value = module.waf.web_acl_arn }
output "waf_web_acl_id"         { value = module.waf.web_acl_id }
output "waf_log_group"          { value = module.waf.cloudwatch_log_group }
output "waf_association_status" { value = module.waf.association_status }
output "waf_dashboard_url"      { value = module.waf.dashboard_url }
