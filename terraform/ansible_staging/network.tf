data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket  = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key     = "team11/network/terraform.tfstate"
    region  = "eu-west-3"
    profile = "team11"
  }
}

locals {
  vpc_id             = data.terraform_remote_state.network.outputs.vpc_id
  public_subnet_ids  = data.terraform_remote_state.network.outputs.public_subnet_ids
  private_subnet_ids = data.terraform_remote_state.network.outputs.private_subnet_ids
  application_sg_id  = data.terraform_remote_state.network.outputs.application_security_group_id
  bastion_sg_id      = data.terraform_remote_state.network.outputs.bastion_security_group_id
}
