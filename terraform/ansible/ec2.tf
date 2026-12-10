
data "aws_vpc" "shared" {

  id = local.vpc_id

}
# Latest Amazon Linux 2023 image
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# ---------- Ansible server ----------
resource "aws_security_group" "ansible" {
  name   = "team11-ansible-sg"
  vpc_id = local.vpc_id

  ingress {
    description     = "SSH from Bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [local.bastion_sg_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "ansible" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = local.private_subnet_ids[0]
  vpc_security_group_ids = [aws_security_group.ansible.id]
  iam_instance_profile   = aws_iam_instance_profile.ansible.name
  key_name               = var.key_name

  # Install Ansible and the tools it needs
  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    dnf install -y ansible-core python3-pip git
  EOF

  root_block_device {
    volume_size = 30
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = var.ansible_server_name
  }
}

# ---------- Docker hosts ----------
resource "aws_security_group" "docker" {
  name   = "team11-docker-host-sg"
  vpc_id = local.vpc_id

  ingress {
    description     = "SSH from Bastion and Ansible"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [local.bastion_sg_id, aws_security_group.ansible.id]
  }

  ingress {
    description = "App port from inside the VPC"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.shared.cidr_block]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "docker_host" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.docker_instance_type
  subnet_id              = local.private_subnet_ids[0]
  vpc_security_group_ids = [aws_security_group.docker.id]
  iam_instance_profile   = aws_iam_instance_profile.docker.name
  key_name               = var.key_name

  # Install Docker and start it on boot
  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    dnf install -y docker
    systemctl enable --now docker
  EOF

  root_block_device {
    volume_size = 30
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = var.docker_server_name  # the Ansible inventory finds the host by this tag
  }
}