# Staging has its OWN state file, separate from prod (team11/ansible-server/terraform.tfstate)
terraform {
  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/staging/docker-host/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "team11"
    encrypt      = true
    use_lockfile = true
  }
}
