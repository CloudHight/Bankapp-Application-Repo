provider "aws" {
  profile = "team11"
  region  = "eu-west-3"
  default_tags {
    tags = {
      Owner     = "Peter"
      Project   = "BankApp"
      ManagedBy = "Terraform"
    }
  }
}

terraform {
  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/autoscaling/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "team11"
    use_lockfile = true
  }
}