resource "aws_iam_policy" "external_secrets_policy" {
  name        = "ExternalSecretsPolicy-ap-southeast-1"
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
          "arn:aws:secretsmanager:ap-southeast-1:*:secret:game-backend/*"
        ]
      }
    ]
  })
  tags = {
    Name    = "external-secrets-policy-ap-southeast-1"
    Region  = "ap-southeast-1"
    Purpose = "External Secrets Operator"
  }
}

data "aws_iam_policy_document" "external_secrets_assume_role" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks.url, "https://", "")}:sub"
      values = [
        "system:serviceaccount:external-secrets:external-secrets",
        "system:serviceaccount:game-app:external-secrets-sa"
      ]
    }
    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks.url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "external_secrets_role" {
  name               = "ExternalSecretsRole-ap-southeast-1"
  assume_role_policy = data.aws_iam_policy_document.external_secrets_assume_role.json

  tags = {
    Name    = "external-secrets-role-ap-southeast-1"
    Region  = "ap-southeast-1"
    Service = "external-secrets"
  }
}

resource "aws_iam_role_policy_attachment" "external_secrets_attach" {
  policy_arn = aws_iam_policy.external_secrets_policy.arn
  role       = aws_iam_role.external_secrets_role.name
}

output "external_secrets_role_arn" {
  value       = aws_iam_role.external_secrets_role.arn
  description = "IAM Role ARN for External Secrets Operator"
}