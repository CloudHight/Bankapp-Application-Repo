terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/jenkins/terraform.tfstate"
    region       = "eu-west-3"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region              = var.aws_region
  allowed_account_ids = [var.expected_account_id]

  default_tags {
    tags = {
      Project     = "BankApp"
      Team        = "team11"
      Component   = "Jenkins"
      ManagedBy   = "Terraform"
      Environment = "training"
      Owner       = "delightsome"
    }
  }
}
