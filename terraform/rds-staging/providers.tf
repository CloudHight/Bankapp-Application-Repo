terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/staging/rds/terraform.tfstate"
    region       = "eu-west-3"
    use_lockfile = true
    encrypt      = true
    profile      = "team11"
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project     = "BankApp"
      Team        = "team11"
      Environment = var.environment
      ManagedBy   = "Terraform"
      Ticket      = var.jira_ticket
      Owner       = var.owner_tag
    }
  }
}
