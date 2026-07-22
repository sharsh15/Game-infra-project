# EKS Access Entries - Enables AWS Console Resources tab to display workloads
# Required for IAM principals to view pods, deployments, etc. in the EKS console
# (kubectl access uses aws-auth ConfigMap; console uses Access Entries)
#
# NOTE:
# Access Entries require the cluster authentication mode to be API or API_AND_CONFIG_MAP.
# We set this on cluster creation in `eks.tf` via `access_config`.

variable "eks_access_entry_principal_arns" {
  description = "IAM principal ARNs (users/roles) allowed to access cluster via EKS console Resources tab"
  type        = list(string)
  default = [
    "arn:aws:iam::YOUR_AWS_ACCOUNT_ID:user/devops-user",
    "arn:aws:iam::YOUR_AWS_ACCOUNT_ID:root",
    "arn:aws:iam::YOUR_AWS_ACCOUNT_ID:user/jenkins-ci-user"
  ]
}

resource "aws_eks_access_entry" "console_access_eu_central_1" {
  for_each = toset(var.eks_access_entry_principal_arns)

  cluster_name  = aws_eks_cluster.eks_cluster_eu_central_1.name
  principal_arn = each.value
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "cluster_admin_eu_central_1" {
  for_each = toset(var.eks_access_entry_principal_arns)

  cluster_name  = aws_eks_cluster.eks_cluster_eu_central_1.name
  principal_arn = each.value
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.console_access_eu_central_1]
}
