# Creating Nexus server
resource "aws_instance" "nexus" {
  ami                         = "ami-07e2228b15c924cbb"
  instance_type               = "t2.large"
  vpc_security_group_ids      = [aws_security_group.nexus_sg.id]
  subnet_id                   = data.terraform_remote_state.network.outputs.private_subnet_ids[0]
  key_name                    = var.keypair
  user_data                   = file("userdata.sh")
  iam_instance_profile = aws_iam_instance_profile.nexus.name
   
  tags = {
    Name = "${var.name}-nexus"
  }
}

# Security Group
resource "aws_security_group" "nexus_sg" {
  name = "${var.name}-nexus-sg"
  description = "nexus-sg"
  vpc_id = data.terraform_remote_state.network.outputs.vpc_id

  ingress {   
    description = "ssh-port"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    security_groups = [data.terraform_remote_state.network.outputs.bastion_security_group_id]
  }

  ingress {
    description = "nexus-defaultport"
    from_port   = 8081
    to_port     = 8081
    protocol    = "tcp"
    cidr_blocks = ["10.11.0.0/16"]
  }

  ingress {
    description = "docker-registryport"
    from_port   = 8085
    to_port     = 8085
    protocol    = "tcp"
    cidr_blocks = ["10.11.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}