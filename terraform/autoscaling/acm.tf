data "terraform_remote_state" "acm" {
  backend = "s3"
  config = {
    bucket  = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key     = "team11/dns-ssl/terraform.tfstate"
    region  = "eu-west-3"
    profile = "team11"
  }
}