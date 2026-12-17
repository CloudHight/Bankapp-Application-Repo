terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = "team11"

  default_tags {
    tags = {
      Owner       = "Damian"
      Project     = "BankApp"
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}
