# =============================================================================
# IAM Policy for External Secrets Operator
# =============================================================================
# This allows the External Secrets Operator to read secrets from AWS Secrets Manager
# IRSA for External Secrets Operator (terraform-Frankfurt)

# IAM Policy - What actions External Secrets can perform
resource "aws_iam_policy" "external_secrets_policy" {
  name        = "ExternalSecretsPolicy-eu-central-1"
  description = "IAM policy for External Secrets Operator to read secrets from AWS Secrets Manager"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret",
          "secretsmanager:ListSecrets"
        ]
        Resource = [
          "arn:aws:secretsmanager:eu-central-1:*:secret:game-backend/*"
        ]
      }
    ]
  })

  tags = {
    Name    = "external-secrets-policy-eu-central-1"
    Region  = "eu-central-1"
    Purpose = "External Secrets Operator"
  }
}

# Trust Policy - WHO can assume this role
data "aws_iam_policy_document" "external_secrets_assume_role" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks_eu_central_1.arn]
    }

    # Allow both external-secrets and game-app ServiceAccounts to assume this role
    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks_eu_central_1.url, "https://", "")}:sub"
      values = [
        "system:serviceaccount:external-secrets:external-secrets",
        "system:serviceaccount:game-app:external-secrets-sa"
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks_eu_central_1.url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

# IAM Role
resource "aws_iam_role" "external_secrets_role" {
  name               = "ExternalSecretsRole-eu-central-1"
  assume_role_policy = data.aws_iam_policy_document.external_secrets_assume_role.json

  tags = {
    Name    = "external-secrets-role-eu-central-1"
    Region  = "eu-central-1"
    Service = "external-secrets"
  }
}

# Attach Policy to Role
resource "aws_iam_role_policy_attachment" "external_secrets_attach" {
  policy_arn = aws_iam_policy.external_secrets_policy.arn
  role       = aws_iam_role.external_secrets_role.name
}

# Output the IAM Role ARN (you'll need this for Kubernetes ServiceAccount)
output "external_secrets_role_arn" {
  value       = aws_iam_role.external_secrets_role.arn
  description = "IAM Role ARN for External Secrets Operator"
}

