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
    key            = "global/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

provider "aws" {
  region      = "us-east-1" # Global Accelerator: primary region for provider calls
  sts_region  = "us-east-1"
  max_retries = 3
}

# Regional Terraform state (only regions deployed to S3 backend)
data "terraform_remote_state" "india" {
  backend = "s3"
  config = {
    bucket = "terraform-state-YOUR_AWS_ACCOUNT_ID"
    key    = "india/terraform.tfstate"
    region = "ap-south-1"
  }
}
