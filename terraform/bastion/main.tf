# create baston_host
resource "aws_instance" "bastion-host" {
  ami                         = "ami-07e2228b15c924cbb"
  instance_type               = "t2.micro"
  subnet_id                   = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
  associate_public_ip_address = true
  vpc_security_group_ids      = [data.terraform_remote_state.network.outputs.bastion_security_group_id]
  key_name                    = var.keypair
  user_data                   = <<-EOF
#!/bin/bash
sudo hostnamectl set-hostname bastion
EOF
  tags = {
    Name = "${var.name}-bastion-server"
  }
}