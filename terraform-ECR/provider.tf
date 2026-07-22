terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 5.68.0"
    }
  }

  backend "s3" {
    bucket         = "terraform-state-YOUR_AWS_ACCOUNT_ID"
    key            = "ecr/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

# ECR is regional but replication config is account-level.
# Primary region is ap-south-1 — Jenkins pushes here, replication handles the rest.
provider "aws" {
  region      = "ap-south-1"
  sts_region  = "us-east-1"
  max_retries = 3
}
