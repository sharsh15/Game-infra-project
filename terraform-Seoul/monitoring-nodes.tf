# Separate node group for monitoring stack
# This prevents monitoring pods from competing with game backend pods
# Scaled to 0 by default — CloudWatch observability replaces self-hosted Prometheus/Loki

resource "aws_eks_node_group" "monitoring-nodes" {
  cluster_name    = aws_eks_cluster.eks_cluster_ap_northeast_2.name
  node_group_name = "monitoring-nodes-ap-northeast-2"
  node_role_arn   = aws_iam_role.nodes_ap_northeast_2.arn # Reuse same IAM role

  subnet_ids = [
    aws_subnet.private_ap_northeast_2a.id,
    aws_subnet.private_ap_northeast_2b.id
  ]

  capacity_type  = "ON_DEMAND"
  instance_types = ["t3.medium"] # Can use t3.small for cost savings

  scaling_config {
    desired_size = 0 # Monitoring doesn't need to scale
    max_size     = 2 # Max 2 nodes for monitoring (redundancy)
    min_size     = 0 # Always keep 0 unless self-hosted monitoring is needed
  }

  update_config {
    max_unavailable = 1 # Allow 1 node unavailable during updates (minimum required)
  }

  labels = {
    role   = "monitoring" # Label to identify monitoring nodes
    Region = "ap-northeast-2"
  }

  # Note: Taints must be applied via kubectl after nodes are created
  # Run: kubectl taint nodes -l role=monitoring monitoring=true:NoSchedule

  tags = {
    Name                                                   = "eks-monitoring-nodes-ap-northeast-2"
    Region                                                 = "ap-northeast-2"
    "k8s.io/cluster-autoscaler/enabled"                    = "true"
    "k8s.io/cluster-autoscaler/eks_cluster_ap_northeast_2" = "owned"
  }

  depends_on = [
    aws_iam_role_policy_attachment.nodes_ap_northeast_2_AmazonEKSWorkerNodePolicy,
    aws_iam_role_policy_attachment.nodes_ap_northeast_2_AmazonEKS_CNI_Policy,
    aws_iam_role_policy_attachment.nodes_ap_northeast_2_AmazonEC2ContainerRegistryReadOnly,
  ]
}
