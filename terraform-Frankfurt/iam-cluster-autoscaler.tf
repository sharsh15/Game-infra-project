# ========================================
# IAM Policy for Cluster Autoscaler
# ========================================
# This policy defines what AWS actions the Cluster Autoscaler can perform

resource "aws_iam_policy" "cluster_autoscaler_policy" {
  name        = "AmazonEKSClusterAutoscalerPolicy-eu-central-1"
  description = "IAM policy for EKS Cluster Autoscaler to manage node scaling"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # READ-ONLY permissions to discover and monitor Auto Scaling Groups
      {
        Effect = "Allow"
        Action = [
          "autoscaling:DescribeAutoScalingGroups",    # List all Auto Scaling Groups
          "autoscaling:DescribeAutoScalingInstances", # Get info about EC2 instances in ASGs
          "autoscaling:DescribeLaunchConfigurations", # Get launch configuration details
          "autoscaling:DescribeScalingActivities",    # Check scaling activity logs
          "autoscaling:DescribeTags",                 # Read tags to find managed node groups
          "ec2:DescribeInstanceTypes",                # Get EC2 instance type details (CPU, memory)
          "ec2:DescribeLaunchTemplateVersions"        # Get launch template info for node groups
        ]
        Resource = "*"
      },
      # WRITE permissions to actually scale node groups
      {
        Effect = "Allow"
        Action = [
          "autoscaling:SetDesiredCapacity",                  # Set number of nodes (e.g., 2 → 4)
          "autoscaling:TerminateInstanceInAutoScalingGroup", # Remove a specific node when scaling down
          "ec2:DescribeImages",                              # Get AMI details for new nodes
          "ec2:GetInstanceTypesFromInstanceRequirements",    # For mixed instance types
          "eks:DescribeNodegroup"                            # Get EKS node group details
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name    = "cluster-autoscaler-policy-eu-central-1"
    Region  = "eu-central-1"
    Purpose = "EKS Cluster Autoscaler"
  }
}

# ========================================
# Trust Policy (AssumeRole Policy)
# ========================================
# This defines WHO can use this IAM role
# In our case: only the "cluster-autoscaler" ServiceAccount in Kubernetes

data "aws_iam_policy_document" "cluster_autoscaler_assume_role" {
  statement {
    # Allow assuming this role using Web Identity (OIDC)
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    # The principal is the OIDC provider (EKS cluster's identity provider)
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks_eu_central_1.arn]
    }

    # Condition 1: Only allow the specific ServiceAccount to assume this role
    # Format: system:serviceaccount:<namespace>:<serviceaccount-name>
    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks_eu_central_1.url, "https://", "")}:sub"
      values   = ["system:serviceaccount:kube-system:cluster-autoscaler"]
    }

    # Condition 2: Verify the audience is AWS STS
    # This ensures the token is meant for AWS authentication
    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks_eu_central_1.url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

# ========================================
# IAM Role for Cluster Autoscaler
# ========================================
# This is the actual IAM role that the Cluster Autoscaler pod will assume

resource "aws_iam_role" "cluster_autoscaler_role" {
  name               = "AmazonEKSClusterAutoscalerRole-eu-central-1"
  assume_role_policy = data.aws_iam_policy_document.cluster_autoscaler_assume_role.json

  tags = {
    Name    = "eks-cluster-autoscaler-role-eu-central-1"
    Region  = "eu-central-1"
    Service = "cluster-autoscaler"
  }
}

# ========================================
# Attach Policy to Role
# ========================================
# Connect the permissions (policy) to the role

resource "aws_iam_role_policy_attachment" "cluster_autoscaler_attach" {
  policy_arn = aws_iam_policy.cluster_autoscaler_policy.arn
  role       = aws_iam_role.cluster_autoscaler_role.name
}
