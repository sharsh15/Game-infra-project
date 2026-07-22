# =============================================================================
# ECR — Primary repository (ap-south-1)
# All other regions pull from local replicas via ECR replication below.
# Node groups already have AmazonEC2ContainerRegistryReadOnly — no imagePullSecrets needed.
# =============================================================================

data "aws_caller_identity" "current" {}

resource "aws_ecr_repository" "game_backend" {
  name                 = "game-backend"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name        = "game-backend"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

# Keep only the 10 most recent images per tag prefix to control storage cost
resource "aws_ecr_lifecycle_policy" "game_backend" {
  repository = aws_ecr_repository.game_backend.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 10 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v"]
          countType     = "imageCountMoreThan"
          countNumber   = 10
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Remove untagged images after 1 day"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      }
    ]
  })
}

# =============================================================================
# ECR Replication — push once to ap-south-1, replicate to all 5 other regions
# =============================================================================

resource "aws_ecr_replication_configuration" "game_backend" {
  replication_configuration {

    rule {
      destination {
        region      = "us-east-1"
        registry_id = data.aws_caller_identity.current.account_id
      }
      destination {
        region      = "eu-central-1"
        registry_id = data.aws_caller_identity.current.account_id
      }
      destination {
        region      = "ap-northeast-2"
        registry_id = data.aws_caller_identity.current.account_id
      }
      destination {
        region      = "ap-southeast-1"
        registry_id = data.aws_caller_identity.current.account_id
      }
      destination {
        region      = "us-west-1"
        registry_id = data.aws_caller_identity.current.account_id
      }

      repository_filter {
        filter      = "game-backend"
        filter_type = "PREFIX_MATCH"
      }
    }
  }
}

# =============================================================================
# ECR Push policy — allows Jenkins (jenkins-ci-user) to push images
# =============================================================================

resource "aws_ecr_repository_policy" "game_backend" {
  repository = aws_ecr_repository.game_backend.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowJenkinsPush"
        Effect = "Allow"
        Principal = {
          AWS = data.aws_iam_user.jenkins_ci_user.arn
        }
        Action = [
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:BatchCheckLayerAvailability",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeRepositories",
          "ecr:GetRepositoryPolicy",
          "ecr:ListImages"
        ]
      }
    ]
  })
}
