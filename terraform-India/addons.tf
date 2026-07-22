# Define CoreDNS addon
resource "aws_eks_addon" "coredns" {
  cluster_name                = aws_eks_cluster.eks_cluster.name
  addon_name                  = "coredns"
  addon_version               = "v1.13.2-eksbuild.1" # Latest for K8s 1.35 (was v1.12.4-eksbuild.1)
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private-nodes]
}

# Define kube-proxy addon
resource "aws_eks_addon" "kube_proxy" {
  cluster_name  = aws_eks_cluster.eks_cluster.name
  addon_name    = "kube-proxy"
  addon_version = "v1.35.0-eksbuild.2" # Latest for K8s 1.35 (was v1.34.1-eksbuild.2)
}

# Define Amazon VPC CNI addon
resource "aws_eks_addon" "vpc_cni" {
  cluster_name                = aws_eks_cluster.eks_cluster.name
  addon_name                  = "vpc-cni"
  addon_version               = "v1.21.1-eksbuild.3" # Latest for K8s 1.35 (was v1.21.1-eksbuild.1)
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private-nodes]
}

# Define EBS CSI Driver addon
resource "aws_eks_addon" "aws_ebs_csi_driver" {
  cluster_name                = aws_eks_cluster.eks_cluster.name
  addon_name                  = "aws-ebs-csi-driver"
  addon_version               = "v1.56.0-eksbuild.1" # Latest for K8s 1.35 (was v1.54.0-eksbuild.1)
  service_account_role_arn    = aws_iam_role.ebs_csi_driver_role.arn
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private-nodes]
}

# Define Metrics Server addon
resource "aws_eks_addon" "metrics_server" {
  cluster_name                = aws_eks_cluster.eks_cluster.name
  addon_name                  = "metrics-server"
  addon_version               = "v0.8.1-eksbuild.1" # Latest for K8s 1.35 (was v0.8.0-eksbuild.6)
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private-nodes]
}


