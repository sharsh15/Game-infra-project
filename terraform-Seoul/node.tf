resource "aws_iam_role" "nodes_ap_northeast_2" {
  name = "eks-node-group-ap-northeast-2"

  assume_role_policy = jsonencode({
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
    Version = "2012-10-17"
  })

  tags = {
    Name   = "eks-node-group-role-ap-northeast-2"
    Region = "ap-northeast-2"
  }
}

resource "aws_iam_role_policy_attachment" "nodes_ap_northeast_2_AmazonEKSWorkerNodePolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.nodes_ap_northeast_2.name
}

resource "aws_iam_role_policy_attachment" "nodes_ap_northeast_2_AmazonEKS_CNI_Policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.nodes_ap_northeast_2.name
}

resource "aws_iam_role_policy_attachment" "nodes_ap_northeast_2_AmazonEC2ContainerRegistryReadOnly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.nodes_ap_northeast_2.name
}

resource "aws_eks_node_group" "private_nodes_ap_northeast_2" {
  cluster_name    = aws_eks_cluster.eks_cluster_ap_northeast_2.name
  node_group_name = "private-nodes-ap-northeast-2"
  node_role_arn   = aws_iam_role.nodes_ap_northeast_2.arn

  subnet_ids = [
    aws_subnet.private_ap_northeast_2a.id,
    aws_subnet.private_ap_northeast_2b.id
  ]

  capacity_type  = "ON_DEMAND"
  instance_types = ["t3.medium"]

  scaling_config {
    desired_size = 2
    max_size     = 5 # Max 5 nodes to support HPA maxReplicas: 15
    min_size     = 2
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    role   = "general"
    Region = "ap-northeast-2"
  }

  tags = {
    Name                                                   = "eks-node-group-ap-northeast-2"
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