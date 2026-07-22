data "aws_iam_policy_document" "test_oidc_assume_role_policy_eu_central_1" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks_eu_central_1.url, "https://", "")}:sub"
      values   = ["system:serviceaccount:default:aws-test"]
    }

    principals {
      identifiers = [aws_iam_openid_connect_provider.eks_eu_central_1.arn]
      type        = "Federated"
    }
  }
}

resource "aws_iam_role" "test_oidc_eu_central_1" {
  assume_role_policy = data.aws_iam_policy_document.test_oidc_assume_role_policy_eu_central_1.json
  name               = "test-oidc-eu-central-1"
}

resource "aws_iam_policy" "test_policy_eu_central_1" {
  name = "test-policy-eu-central-1"

  policy = jsonencode({
    Statement = [{
      Action = [
        "s3:ListAllMyBuckets",
        "s3:GetBucketLocation"
      ]
      Effect   = "Allow"
      Resource = "arn:aws:s3:::*"
    }]
    Version = "2012-10-17"
  })
}

resource "aws_iam_role_policy_attachment" "test_attach_eu_central_1" {
  role       = aws_iam_role.test_oidc_eu_central_1.name
  policy_arn = aws_iam_policy.test_policy_eu_central_1.arn
}