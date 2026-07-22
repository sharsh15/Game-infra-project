# =============================================================================
# IAM — permissions for jenkins-ci-user (Terraform + CI/CD)
# Uses managed policies (max 6144 bytes each) instead of inline policies
# (max 2048 bytes) to avoid the per-user inline policy size limit.
# =============================================================================

data "aws_iam_user" "jenkins_ci_user" {
  user_name = "jenkins-ci-user"
}

# -----------------------------------------------------------------------------
# ECR policy — create/manage repos and push images from Jenkins
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "devops_ecr" {
  name        = "devops-ecr-policy"
  description = "Allows devops-user to manage ECR repositories and push images"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ECRManage"
        Effect = "Allow"
        Action = [
          # Repository lifecycle (Terraform create/destroy)
          "ecr:CreateRepository",
          "ecr:DeleteRepository",
          "ecr:DescribeRepositories",
          "ecr:GetRepositoryPolicy",
          "ecr:SetRepositoryPolicy",
          "ecr:DeleteRepositoryPolicy",
          "ecr:TagResource",
          "ecr:UntagResource",
          "ecr:ListTagsForResource",

          # Lifecycle policies (Terraform)
          "ecr:PutLifecyclePolicy",
          "ecr:GetLifecyclePolicy",
          "ecr:DeleteLifecyclePolicy",

          # Replication (Terraform)
          "ecr:PutReplicationConfiguration",
          "ecr:DescribeRegistry",

          # Image scanning config
          "ecr:PutImageScanningConfiguration",

          # Image push (Jenkins pipeline)
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",

          # Image pull verification
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:ListImages",
          "ecr:DescribeImages",

          # Image scanning — view results in CI and CLI
          "ecr:DescribeImageScanFindings",
          "ecr:StartImageScan"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_user_policy_attachment" "jenkins_ecr" {
  user       = data.aws_iam_user.jenkins_ci_user.user_name
  policy_arn = aws_iam_policy.devops_ecr.arn
}

# -----------------------------------------------------------------------------
# WAFv2 policy — create/manage Web ACLs in all 6 regions via Terraform
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "devops_waf" {
  name        = "devops-waf-policy"
  description = "Allows devops-user to manage WAFv2 Web ACLs and CloudWatch log groups for WAF"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "WAFv2Manage"
        Effect = "Allow"
        Action = [
          # Web ACL lifecycle (Terraform create/update/destroy)
          "wafv2:CreateWebACL",
          "wafv2:UpdateWebACL",
          "wafv2:DeleteWebACL",
          "wafv2:GetWebACL",
          "wafv2:ListWebACLs",

          # Logging (aws_wafv2_web_acl_logging_configuration)
          "wafv2:PutLoggingConfiguration",
          "wafv2:GetLoggingConfiguration",
          "wafv2:DeleteLoggingConfiguration",
          "wafv2:ListLoggingConfigurations",

          # ALB association (aws_wafv2_web_acl_association)
          "wafv2:AssociateWebACL",
          "wafv2:DisassociateWebACL",
          "wafv2:GetWebACLForResource",
          "wafv2:ListResourcesForWebACL",

          # Tagging
          "wafv2:TagResource",
          "wafv2:UntagResource",
          "wafv2:ListTagsForResource",

          # Managed rule groups (referenced in rules)
          "wafv2:ListAvailableManagedRuleGroups",
          "wafv2:DescribeManagedRuleGroup"
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchLogsForWAF"
        Effect = "Allow"
        Action = [
          # CloudWatch Log Group for WAF logs (name must start with aws-waf-logs-)
          "logs:CreateLogGroup",
          "logs:DeleteLogGroup",
          "logs:DescribeLogGroups",
          "logs:PutRetentionPolicy",
          "logs:TagResource",
          "logs:UntagResource",
          "logs:ListTagsForResource",
          "logs:ListTagsLogGroup",
          "logs:TagLogGroup"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_user_policy_attachment" "jenkins_waf" {
  user       = data.aws_iam_user.jenkins_ci_user.user_name
  policy_arn = aws_iam_policy.devops_waf.arn
}

# Terraform state permissions (S3 + DynamoDB lock) are attached as an inline
# user policy on jenkins-ci-user in the console — not managed here, because
# jenkins-ci-user is at the 10 managed-policy attachment limit.
