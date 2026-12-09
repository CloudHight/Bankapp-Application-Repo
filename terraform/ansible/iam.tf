data "aws_caller_identity" "current" {}

locals {
  scripts_bucket = "${var.scripts_bucket_prefix}-${data.aws_caller_identity.current.account_id}"
}

resource "aws_iam_role" "ansible" {
  name = "${var.ansible_server_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Lets you (and Jenkins) reach the server through SSM instead of SSH
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ansible.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}



resource "aws_iam_instance_profile" "ansible" {
  name = "${var.ansible_server_name}-profile"
  role = aws_iam_role.ansible.name
}

# ---------- Docker host ----------
resource "aws_iam_role" "docker" {
  name = "team11-docker-host-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Reach the Docker host through SSM
resource "aws_iam_role_policy_attachment" "docker_ssm" {
  role       = aws_iam_role.docker.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}


resource "aws_iam_instance_profile" "docker" {
  name = "team11-docker-host-profile"
  role = aws_iam_role.docker.name
}
