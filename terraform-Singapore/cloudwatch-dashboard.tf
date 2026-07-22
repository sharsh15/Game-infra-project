# CloudWatch dashboard for game-backend on EKS (Singapore)
locals {
  cw_dashboard_name = "GameBackend-EKS-${var.region}"
}

resource "aws_cloudwatch_dashboard" "game_backend" {
  dashboard_name = local.cw_dashboard_name
  dashboard_body = templatefile("${path.module}/cloudwatch-dashboard.json.tpl", {
    cluster_name       = aws_eks_cluster.eks_cluster_ap_southeast_1.name
    region             = var.region
    log_group          = aws_cloudwatch_log_group.container_insights_application.name
    alarm_high_cpu_arn = aws_cloudwatch_metric_alarm.game_backend_high_cpu.arn
    alarm_mongodb_arn  = aws_cloudwatch_metric_alarm.mongodb_disconnected.arn
    alarm_restarts_arn = aws_cloudwatch_metric_alarm.game_backend_pod_restarts.arn
  })
}

# --- Alarms (replace Alertmanager for basic infra/app signals) ---

resource "aws_cloudwatch_metric_alarm" "game_backend_pod_restarts" {
  alarm_name          = "game-backend-pod-restarts-${var.region}"
  alarm_description   = "game-backend pods restarting frequently"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "pod_number_of_container_restarts"
  namespace           = "ContainerInsights"
  period              = 300
  statistic           = "Sum"
  threshold           = 3
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_eks_cluster.eks_cluster_ap_southeast_1.name
    Namespace   = "game-app"
  }
}

resource "aws_cloudwatch_metric_alarm" "game_backend_high_cpu" {
  alarm_name          = "game-backend-high-cpu-${var.region}"
  alarm_description   = "game-backend pod CPU above 80%"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "pod_cpu_utilization"
  namespace           = "ContainerInsights"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_eks_cluster.eks_cluster_ap_southeast_1.name
    Namespace   = "game-app"
  }
}

resource "aws_cloudwatch_metric_alarm" "mongodb_disconnected" {
  alarm_name          = "game-backend-mongodb-down-${var.region}"
  alarm_description   = "MongoDB connection metric is 0"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "game_backend_database_connections"
  namespace           = "GameBackend"
  period              = 60
  statistic           = "Minimum"
  threshold           = 1
  treat_missing_data  = "notBreaching"

  dimensions = {
    database = "mongodb"
  }
}
