resource "aws_iam_role" "eks_us_east_1" {
  name = "eks-cluster-role-us-east-1"

  assume_role_policy = <<POLICY
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "eks.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
POLICY

  tags = {
    Name   = "eks-cluster-role-us-east-1"
    Region = "us-east-1"
  }
}

resource "aws_iam_role_policy_attachment" "eks-AmazonEKSClusterPolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks_us_east_1.name
}

# Create before EKS cluster so EKS reuses this group instead of auto-creating a duplicate.
resource "aws_cloudwatch_log_group" "eks_control_plane" {
  name              = "/aws/eks/eks_cluster_us_east_1/cluster"
  retention_in_days = 30

  tags = {
    Name    = "eks-control-plane-logs"
    Cluster = "eks_cluster_us_east_1"
    Region  = "us-east-1"
  }
}

resource "aws_eks_cluster" "eks_cluster_us_east_1" {
  name     = "eks_cluster_us_east_1"
  role_arn = aws_iam_role.eks_us_east_1.arn

  access_config {
    authentication_mode = "API_AND_CONFIG_MAP"
  }

  enabled_cluster_log_types = ["api", "audit", "authenticator"]

  vpc_config {
    subnet_ids = [
      aws_subnet.private_us_east_1a.id,
      aws_subnet.private_us_east_1b.id,
      aws_subnet.public_us_east_1a.id,
      aws_subnet.public_us_east_1b.id
    ]
  }

  tags = {
    Name   = "eks-cluster-us-east-1"
    Region = "us-east-1"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks-AmazonEKSClusterPolicy,
    aws_cloudwatch_log_group.eks_control_plane,
  ]
}
