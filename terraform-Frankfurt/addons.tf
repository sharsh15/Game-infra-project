# Define CoreDNS addon
resource "aws_eks_addon" "coredns_eu_central_1" {
  cluster_name                = aws_eks_cluster.eks_cluster_eu_central_1.name
  addon_name                  = "coredns"
  addon_version               = "v1.13.2-eksbuild.1"
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private_nodes_eu_central_1]
}

# Define kube-proxy addon
resource "aws_eks_addon" "kube_proxy_eu_central_1" {
  cluster_name  = aws_eks_cluster.eks_cluster_eu_central_1.name
  addon_name    = "kube-proxy"
  addon_version = "v1.35.0-eksbuild.2"
}

# Define Amazon VPC CNI addon
resource "aws_eks_addon" "vpc_cni_eu_central_1" {
  cluster_name                = aws_eks_cluster.eks_cluster_eu_central_1.name
  addon_name                  = "vpc-cni"
  addon_version               = "v1.21.1-eksbuild.3"
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private_nodes_eu_central_1]
}

# Define EBS CSI Driver addon
resource "aws_eks_addon" "aws_ebs_csi_driver_eu_central_1" {
  cluster_name                = aws_eks_cluster.eks_cluster_eu_central_1.name
  addon_name                  = "aws-ebs-csi-driver"
  service_account_role_arn    = aws_iam_role.ebs_csi_driver_role_eu_central_1.arn
  addon_version               = "v1.56.0-eksbuild.1"
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private_nodes_eu_central_1]
}

resource "aws_eks_addon" "metrics_server_eu_central_1" {
  cluster_name                = aws_eks_cluster.eks_cluster_eu_central_1.name
  addon_name                  = "metrics-server"
  addon_version               = "v0.8.1-eksbuild.1"
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.private_nodes_eu_central_1]
}