data "aws_vpc" "shared" {
  id = local.vpc_id
}

# One Ansible server (built by terraform/ansible) deploys to BOTH staging and prod,
# so staging has no Ansible server of its own. Looked up by name: apply terraform/ansible first.
data "aws_security_group" "ansible" {
  name   = "team11-ansible-sg"
  vpc_id = local.vpc_id
}

# Latest Amazon Linux 2023 image (same as prod, so what works here works there)
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# ---------- Staging Docker host ----------
resource "aws_security_group" "docker" {
  name   = "team11-${var.environment}-docker-host-sg"
  vpc_id = local.vpc_id

  ingress {
    description     = "SSH from Bastion and the shared (prod stack) Ansible server"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [local.bastion_sg_id, data.aws_security_group.ansible.id]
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

  tags = {
    Name = "team11-${var.environment}-docker-host-sg"
  }
}

resource "aws_instance" "docker_host" {
  ami           = data.aws_ami.al2023.id
  instance_type = var.docker_instance_type
  subnet_id     = local.private_subnet_ids[0]

  # the sg of docker + the application sg, which is the group the staging RDS allows on 3306
  vpc_security_group_ids = [aws_security_group.docker.id, local.application_sg_id]

  # Staging app profile: can read the staging DB secret
  iam_instance_profile = data.aws_iam_instance_profile.docker.name
  key_name             = var.key_name

  # Install Docker and start it on boot; jq is used by scripts/load-db-secret.sh
  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    dnf install -y docker jq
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
    Name = var.docker_server_name # the Ansible inventory finds the host by this tag
    Role = "docker-host"
  }
}
