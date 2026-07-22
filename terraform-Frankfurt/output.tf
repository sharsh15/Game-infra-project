output "test_policy_arns" {
  value = aws_iam_role.test_oidc_eu_central_1.arn
}

# EKS Cluster Outputs
output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.eks_cluster_eu_central_1.name
}

output "eks_cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = aws_eks_cluster.eks_cluster_eu_central_1.endpoint
}

output "eks_cluster_version" {
  description = "Kubernetes version of the EKS cluster"
  value       = aws_eks_cluster.eks_cluster_eu_central_1.version
}

output "eks_cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.eks_cluster_eu_central_1.arn
}

output "eks_cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = aws_eks_cluster.eks_cluster_eu_central_1.certificate_authority[0].data
}

# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.vpc_eu_central_1.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.vpc_eu_central_1.cidr_block
}

# Subnet Outputs
output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value = [
    aws_subnet.private_eu_central_1a.id,
    aws_subnet.private_eu_central_1b.id
  ]
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value = [
    aws_subnet.public_eu_central_1a.id,
    aws_subnet.public_eu_central_1b.id
  ]
}

output "all_subnet_ids" {
  description = "IDs of all subnets"
  value = [
    aws_subnet.private_eu_central_1a.id,
    aws_subnet.private_eu_central_1b.id,
    aws_subnet.public_eu_central_1a.id,
    aws_subnet.public_eu_central_1b.id
  ]
}

# IAM Role Outputs
output "eks_cluster_role_arn" {
  description = "ARN of the EKS cluster IAM role"
  value       = aws_iam_role.eks_eu_central_1.arn
}

output "eks_node_group_role_arn" {
  description = "ARN of the EKS node group IAM role"
  value       = aws_iam_role.nodes_eu_central_1.arn
}

output "cluster_autoscaler_role_arn" {
  description = "ARN of the Cluster Autoscaler IAM role (use this in ServiceAccount annotation)"
  value       = aws_iam_role.cluster_autoscaler_role.arn
}

# Node Group Outputs
output "node_group_name" {
  description = "Name of the EKS node group"
  value       = aws_eks_node_group.private_nodes_eu_central_1.node_group_name
}

output "monitoring_node_group_name" {
  description = "Name of the EKS monitoring node group"
  value       = aws_eks_node_group.monitoring-nodes.node_group_name
}

output "node_group_arn" {
  description = "ARN of the EKS node group"
  value       = aws_eks_node_group.private_nodes_eu_central_1.arn
}

output "monitoring_node_group_arn" {
  description = "ARN of the EKS monitoring node group"
  value       = aws_eks_node_group.monitoring-nodes.arn
}

output "node_group_status" {
  description = "Status of the EKS node group"
  value       = aws_eks_node_group.private_nodes_eu_central_1.status
}

output "monitoring_node_group_status" {
  description = "Status of the EKS monitoring node group"
  value       = aws_eks_node_group.monitoring-nodes.status
}

output "node_group_instance_types" {
  description = "Instance types used in the node group"
  value       = aws_eks_node_group.private_nodes_eu_central_1.instance_types
}

output "monitoring_node_group_instance_types" {
  description = "Instance types used in the monitoring node group"
  value       = aws_eks_node_group.monitoring-nodes.instance_types
}

output "monitoring_node_group_scaling_config" {
  description = "Scaling configuration of the monitoring node group"
  value = {
    desired_size = aws_eks_node_group.monitoring-nodes.scaling_config[0].desired_size
    max_size     = aws_eks_node_group.monitoring-nodes.scaling_config[0].max_size
    min_size     = aws_eks_node_group.monitoring-nodes.scaling_config[0].min_size
  }
}

output "node_group_scaling_config" {
  description = "Scaling configuration of the node group"
  value = {
    desired_size = aws_eks_node_group.private_nodes_eu_central_1.scaling_config[0].desired_size
    max_size     = aws_eks_node_group.private_nodes_eu_central_1.scaling_config[0].max_size
    min_size     = aws_eks_node_group.private_nodes_eu_central_1.scaling_config[0].min_size
  }
}

# IAM Policy Outputs
output "test_policy_name" {
  description = "Name of the test IAM policy"
  value       = aws_iam_policy.test_policy_eu_central_1.name
}

output "test_policy_arn" {
  description = "ARN of the test IAM policy"
  value       = aws_iam_policy.test_policy_eu_central_1.arn
}

# OIDC Provider Outputs
output "oidc_provider_arn" {
  description = "ARN of the OIDC provider"
  value       = aws_iam_openid_connect_provider.eks_eu_central_1.arn
}

output "oidc_provider_url" {
  description = "URL of the OIDC provider"
  value       = aws_iam_openid_connect_provider.eks_eu_central_1.url
}

# kubectl Configuration Command
output "kubectl_config_command" {
  description = "Command to configure kubectl for the EKS cluster"
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${aws_eks_cluster.eks_cluster_eu_central_1.name}"
}

# Cluster Access Information
output "cluster_access_info" {
  description = "Information needed to access the EKS cluster"
  value = {
    cluster_name               = aws_eks_cluster.eks_cluster_eu_central_1.name
    region                     = var.region
    endpoint                   = aws_eks_cluster.eks_cluster_eu_central_1.endpoint
    certificate_authority_data = aws_eks_cluster.eks_cluster_eu_central_1.certificate_authority[0].data
  }
}

# CloudWatch observability outputs
output "cloudwatch_dashboard_name" {
  description = "CloudWatch dashboard name for game-backend"
  value       = aws_cloudwatch_dashboard.game_backend.dashboard_name
}

output "cloudwatch_dashboard_url" {
  description = "Direct URL to the CloudWatch dashboard"
  value       = "https://${var.region}.console.aws.amazon.com/cloudwatch/home?region=${var.region}#dashboards/dashboard/${aws_cloudwatch_dashboard.game_backend.dashboard_name}"
}

output "cloudwatch_log_group_application" {
  description = "CloudWatch log group for container stdout logs"
  value       = aws_cloudwatch_log_group.container_insights_application.name
}

output "adot_collector_role_arn" {
  description = "IAM role ARN for ADOT collector ServiceAccount"
  value       = aws_iam_role.adot_collector.arn
}
