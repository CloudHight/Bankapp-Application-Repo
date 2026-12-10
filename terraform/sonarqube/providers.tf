terraform {
  # use_lockfile (S3 native locking) requires Terraform 1.10 or newer
  required_version = ">= 1.10.0"

  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/sonarqube/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "team11"
    encrypt      = true
    use_lockfile = true
  }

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
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project   = "BankApp"
      Ticket    = "DBA-20"
      ManagedBy = "Terraform"
      Owner     = "Kachi"
    }
  }
}
