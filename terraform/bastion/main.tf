# create baston_host
resource "aws_instance" "bastion-host" {
  ami                         = "ami-07e2228b15c924cbb"
  instance_type               = "t2.micro"
  subnet_id                   = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.bastion-sg.id]
  key_name                    = var.keypair
  user_data                   = <<-EOF
#!/bin/bash
echo "${var.private-key}" >> /home/ec2-user/.ssh/id_rsa
chmod 400 /home/ec2-user/.ssh/id_rsa
sudo chown ec2-user:ec2-user /home/ec2-user/.ssh/id_rsa
sudo hostnamectl set-hostname bastion
EOF
  tags = {
    Name = "${var.name}-bastion-server"
  }
}

# Bastion SG
resource "aws_security_group" "bastion-sg" {
  name        = "${var.name}-bastion-sg"
  description = "bastion Security Group"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  # Inbound Rules
  ingress {
    description = "ssh access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "${var.name}-bastion-sg"
  }
}
