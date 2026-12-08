# Creating Nexus server
resource "aws_instance" "nexus" {
  ami                         = "ami-07e2228b15c924cbb"
  instance_type               = "t2.large"
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.nexus_sg.id]
  subnet_id                   = var.subnet_id
  key_name                    = var.keypair
  user_data                   = file("userdata.sh")
   
  tags = {
    Name = "${var.name}-nexus"
  }
}

# Security Group
resource "aws_security_group" "nexus_sg" {
  name = "${var.name}-nexus-sg"
  description = "nexus-sg"
  vpc_id = var.vpc_id

  ingress {   
    description = "ssh-port"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "nexus-defaultport"
    from_port   = 8081
    to_port     = 8081
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "docker-registryport"
    from_port   = 8085
    to_port     = 8085
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "httpsport"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

ingress {
    description = "httpport"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}