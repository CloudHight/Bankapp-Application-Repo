terraform {
  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/app-iam/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "team11"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region  = "eu-west-3"
  profile = "team11"

  default_tags {
    tags = {
      Owner     = "Damian"
      Project   = "BankApp"
      ManagedBy = "Terraform"
      Ticket    = "DBA-55"
    }
  }
}
