
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/dns-ssl/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "team11"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region  = "eu-west-3"
  profile = "team11"
}
