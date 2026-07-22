# CloudWatch observability for EKS — replaces self-hosted Prometheus/Loki for infra + app metrics
#
# Delivers:
#   • Container stdout logs (Pino JSON) → CloudWatch Logs
#   • Container Insights (CPU, memory, pod restarts)
#   • EKS control-plane logs
#
# App Prometheus metrics (/metrics) are scraped by ADOT — see k8s/adot-collector.yaml

locals {
  cluster_name = aws_eks_cluster.eks_cluster_ap_northeast_2.name
  log_prefix   = "/aws/containerinsights/${local.cluster_name}"
}

data "aws_eks_addon_version" "cloudwatch_observability" {
  addon_name         = "amazon-cloudwatch-observability"
  kubernetes_version = aws_eks_cluster.eks_cluster_ap_northeast_2.version
  most_recent        = true
}

resource "aws_cloudwatch_log_group" "container_insights_application" {
  name              = "${local.log_prefix}/application"
  retention_in_days = 30

  tags = {
    Name    = "game-backend-container-logs"
    Cluster = local.cluster_name
    Region  = var.region
  }
}

resource "aws_cloudwatch_log_group" "container_insights_performance" {
  name              = "${local.log_prefix}/performance"
  retention_in_days = 30

  tags = {
    Name    = "container-insights-performance"
    Cluster = local.cluster_name
    Region  = var.region
  }
}

resource "aws_cloudwatch_log_group" "game_backend_metrics_emf" {
  name              = "/aws/game-backend/metrics"
  retention_in_days = 14

  tags = {
    Name   = "game-backend-emf-metrics"
    Region = var.region
  }
}

resource "aws_eks_addon" "amazon_cloudwatch_observability" {
  cluster_name                = aws_eks_cluster.eks_cluster_ap_northeast_2.name
  addon_name                  = "amazon-cloudwatch-observability"
  addon_version               = data.aws_eks_addon_version.cloudwatch_observability.version
  service_account_role_arn    = aws_iam_role.cloudwatch_observability.arn
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  configuration_values = jsonencode({
    containerLogs = { enabled = true }
    agent = {
      config = {
        logs = {
          metrics_collected = {
            kubernetes = {
              enhanced_container_insights = true
            }
          }
        }
      }
    }
  })

  depends_on = [
    aws_eks_node_group.private_nodes_ap_northeast_2,
    aws_iam_role_policy_attachment.cloudwatch_observability_agent,
    aws_cloudwatch_log_group.container_insights_application,
    aws_cloudwatch_log_group.container_insights_performance,
  ]
}
