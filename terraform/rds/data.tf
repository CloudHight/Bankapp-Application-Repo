data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket  = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key     = "team11/network/terraform.tfstate"
    region  = "eu-west-3"
    profile = "team11"
  }
}