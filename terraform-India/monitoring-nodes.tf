# Separate node group for monitoring stack
# This prevents monitoring pods from competing with game backend pods

resource "aws_eks_node_group" "monitoring-nodes" {
  cluster_name    = aws_eks_cluster.eks_cluster.name
  node_group_name = "monitoring-nodes-ap-south-1"
  node_role_arn   = aws_iam_role.nodes.arn # Reuse same IAM role

  subnet_ids = [
    aws_subnet.private-ap-south-1a.id,
    aws_subnet.private-ap-south-1b.id
  ]

  capacity_type  = "ON_DEMAND"
  instance_types = ["t3.medium"] # Can use t3.small for cost savings

  scaling_config {
    desired_size = 0 # Monitoring doesn't need to scale
    max_size     = 2 # Max 2 nodes for monitoring (redundancy)
    min_size     = 0 # Always keep 1 node for monitoring
  }

  update_config {
    max_unavailable = 1 # Allow 1 node unavailable during updates (minimum required)
  }

  labels = {
    role   = "monitoring" # Label to identify monitoring nodes
    Region = "ap-south-1"
  }

  # Note: Taints must be applied via kubectl after nodes are created
  # Run: kubectl taint nodes -l role=monitoring monitoring=true:NoSchedule

  tags = {
    Name                                               = "eks-monitoring-nodes-ap-south-1"
    Region                                             = "ap-south-1"
    "k8s.io/cluster-autoscaler/enabled"                = "true"
    "k8s.io/cluster-autoscaler/eks_cluster_ap_south_1" = "owned"
  }

  depends_on = [
    aws_iam_role_policy_attachment.nodes-AmazonEKSWorkerNodePolicy,
    aws_iam_role_policy_attachment.nodes-AmazonEKS_CNI_Policy,
    aws_iam_role_policy_attachment.nodes-AmazonEC2ContainerRegistryReadOnly,
  ]
}

