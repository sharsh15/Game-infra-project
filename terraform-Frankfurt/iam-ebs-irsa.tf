# IAM Policy for EBS CSI driver
resource "aws_iam_policy" "ebs_csi_policy_eu_central_1" {
  name = "AmazonEBSCSIDriverPolicy-eu-central-1"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Action = [
        "ec2:AttachVolume",
        "ec2:CreateSnapshot",
        "ec2:CreateTags",
        "ec2:CreateVolume",
        "ec2:DeleteSnapshot",
        "ec2:DeleteTags",
        "ec2:DeleteVolume",
        "ec2:DescribeInstances",
        "ec2:DescribeSnapshots",
        "ec2:DescribeTags",
        "ec2:DescribeVolumes",
        "ec2:DescribeAvailabilityZones"
      ],
      Resource = "*"
    }]
  })
}

# OIDC Trust Policy
data "aws_iam_policy_document" "ebs_assume_role_eu_central_1" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks_eu_central_1.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks_eu_central_1.url, "https://", "")}:sub"
      values   = ["system:serviceaccount:kube-system:ebs-csi-controller-sa"]
    }
  }
}

# IAM Role for EBS CSI driver
resource "aws_iam_role" "ebs_csi_driver_role_eu_central_1" {
  name               = "AmazonEKS_EBS_CSI_DriverRole-eu-central-1"
  assume_role_policy = data.aws_iam_policy_document.ebs_assume_role_eu_central_1.json
}

# Attach policy to the role
resource "aws_iam_role_policy_attachment" "ebs_csi_attach_eu_central_1" {
  policy_arn = aws_iam_policy.ebs_csi_policy_eu_central_1.arn
  role       = aws_iam_role.ebs_csi_driver_role_eu_central_1.name
} 