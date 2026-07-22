# IRSA for amazon-cloudwatch-observability EKS add-on (Fluent Bit + CloudWatch agent)
data "aws_iam_policy_document" "cloudwatch_observability_assume" {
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
        "system:serviceaccount:amazon-cloudwatch:cloudwatch-agent",
        "system:serviceaccount:amazon-cloudwatch:fluent-bit",
      ]
    }
  }
}

resource "aws_iam_role" "cloudwatch_observability" {
  name               = "AmazonEKS_CloudWatch_Observability-ap-northeast-2"
  assume_role_policy = data.aws_iam_policy_document.cloudwatch_observability_assume.json

  tags = {
    Name   = "AmazonEKS_CloudWatch_Observability-ap-northeast-2"
    Region = "ap-northeast-2"
  }
}

resource "aws_iam_role_policy_attachment" "cloudwatch_observability_agent" {
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
  role       = aws_iam_role.cloudwatch_observability.name
}

# IRSA for ADOT collector — scrapes game-backend /metrics → CloudWatch EMF
data "aws_iam_policy_document" "adot_collector_assume" {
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
      values   = ["system:serviceaccount:amazon-cloudwatch:adot-collector"]
    }
  }
}

resource "aws_iam_policy" "adot_collector" {
  name = "ADOTCollectorGameBackend-ap-northeast-2"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role" "adot_collector" {
  name               = "AmazonEKS_ADOT_Collector-ap-northeast-2"
  assume_role_policy = data.aws_iam_policy_document.adot_collector_assume.json

  tags = {
    Name   = "AmazonEKS_ADOT_Collector-ap-northeast-2"
    Region = "ap-northeast-2"
  }
}

resource "aws_iam_role_policy_attachment" "adot_collector" {
  policy_arn = aws_iam_policy.adot_collector.arn
  role       = aws_iam_role.adot_collector.name
}
