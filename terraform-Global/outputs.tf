# Global Accelerator Outputs
output "global_accelerator_name" {
  description = "Name of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.game_backend.name
}

output "global_accelerator_arn" {
  description = "ARN of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.game_backend.id
}

output "global_accelerator_dns_name" {
  description = "DNS name of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.game_backend.dns_name
}

output "global_accelerator_ip_addresses" {
  description = "IP addresses of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.game_backend.ip_sets[0].ip_addresses
}

output "global_accelerator_zone_id" {
  description = "Zone ID of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.game_backend.hosted_zone_id
}

# Listener Outputs
output "http_listener_arn" {
  description = "ARN of the HTTP listener"
  value       = aws_globalaccelerator_listener.game_backend_http.id
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener"
  value       = aws_globalaccelerator_listener.game_backend_https.id
}

# Endpoint Group Outputs (empty if region not configured)
output "india_endpoint_group_arn" {
  description = "ARN of the India endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.india[0].id, "")
}

output "frankfurt_endpoint_group_arn" {
  description = "ARN of the Frankfurt endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.frankfurt[0].id, "")
}

output "n_virginia_endpoint_group_arn" {
  description = "ARN of the N. Virginia endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.n_virginia[0].id, "")
}

output "seoul_endpoint_group_arn" {
  description = "ARN of the Seoul endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.seoul[0].id, "")
}

output "singapore_endpoint_group_arn" {
  description = "ARN of the Singapore endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.singapore[0].id, "")
}

output "california_endpoint_group_arn" {
  description = "ARN of the California endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.california[0].id, "")
}

output "india_https_endpoint_group_arn" {
  description = "ARN of the India HTTPS endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.india_https[0].id, "")
}

output "frankfurt_https_endpoint_group_arn" {
  description = "ARN of the Frankfurt HTTPS endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.frankfurt_https[0].id, "")
}

output "n_virginia_https_endpoint_group_arn" {
  description = "ARN of the N. Virginia HTTPS endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.n_virginia_https[0].id, "")
}

output "seoul_https_endpoint_group_arn" {
  description = "ARN of the Seoul HTTPS endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.seoul_https[0].id, "")
}

output "singapore_https_endpoint_group_arn" {
  description = "ARN of the Singapore HTTPS endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.singapore_https[0].id, "")
}

output "california_https_endpoint_group_arn" {
  description = "ARN of the California HTTPS endpoint group"
  value       = try(aws_globalaccelerator_endpoint_group.california_https[0].id, "")
}

# S3 Bucket Outputs
output "flow_logs_bucket_name" {
  description = "Name of the S3 bucket for flow logs"
  value       = aws_s3_bucket.global_accelerator_logs.bucket
}

output "flow_logs_bucket_arn" {
  description = "ARN of the S3 bucket for flow logs"
  value       = aws_s3_bucket.global_accelerator_logs.arn
}

# Load Balancer DNS Names
output "frankfurt_load_balancer_dns" {
  description = "DNS name of the Frankfurt Load Balancer"
  value       = "a1670bbbc83cc45bab37ecc72121f969-b5616bea123efca2.elb.eu-central-1.amazonaws.com"
}

# Connection Information
output "connection_info" {
  description = "Information needed to connect to the Global Accelerator"
  value = {
    dns_name        = aws_globalaccelerator_accelerator.game_backend.dns_name
    ip_addresses    = aws_globalaccelerator_accelerator.game_backend.ip_sets[0].ip_addresses
    zone_id         = aws_globalaccelerator_accelerator.game_backend.hosted_zone_id
    http_port       = 80
    https_port      = 443
    health_check_path = "/health"
  }
}

# Regional cluster info — India from remote state; others show LB config status only
output "regional_clusters" {
  description = "Information about all regional clusters"
  value = {
    india = {
      name          = try(data.terraform_remote_state.india.outputs.eks_cluster_name, "N/A")
      region        = "ap-south-1"
      endpoint      = try(data.terraform_remote_state.india.outputs.eks_cluster_endpoint, "N/A")
      lb_configured = var.lb_arn_india != ""
    }
    frankfurt = {
      name          = "N/A"
      region        = "eu-central-1"
      endpoint      = "N/A"
      lb_configured = var.lb_arn_frankfurt != ""
    }
    n_virginia = {
      name          = "N/A"
      region        = "us-east-1"
      endpoint      = "N/A"
      lb_configured = var.lb_arn_n_virginia != ""
    }
    seoul = {
      name          = "N/A"
      region        = "ap-northeast-2"
      endpoint      = "N/A"
      lb_configured = var.lb_arn_seoul != ""
    }
    singapore = {
      name          = "N/A"
      region        = "ap-southeast-1"
      endpoint      = "N/A"
      lb_configured = var.lb_arn_singapore != ""
    }
    california = {
      name          = "N/A"
      region        = "us-west-1"
      endpoint      = "N/A"
      lb_configured = var.lb_arn_california != ""
    }
  }
} 