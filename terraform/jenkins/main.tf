data "aws_caller_identity" "current" {}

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
  name       = "team11-bankapp-jenkins"
  account_id = data.aws_caller_identity.current.account_id
  partition  = "aws"
  common_tags = {
    Name  = local.name
    Owner = "delightsome"
  }
}

check "target_account" {
  assert {
    condition     = data.aws_caller_identity.current.account_id == var.expected_account_id
    error_message = "AWS credentials target an unexpected account; refusing to plan resources."
  }
}

data "aws_vpc" "selected" {
  id = data.terraform_remote_state.network.outputs.vpc_id
}

data "aws_subnet" "selected" {
  id = data.terraform_remote_state.network.outputs.private_subnet_ids[0]
}

resource "aws_security_group" "jenkins" {
  name        = "${local.name}-sg"
  description = "No inbound access; Jenkins UI is reached through SSM port forwarding"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  egress {
    description = "HTTPS for AWS APIs, GitHub, package repositories, and integrations"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP for operating-system package repositories"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS to the VPC resolver"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [data.aws_vpc.selected.cidr_block]
  }

  egress {
    description = "DNS over TCP to the VPC resolver"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.selected.cidr_block]
  }

  egress {
    description = "Amazon Time Sync"
    from_port   = 123
    to_port     = 123
    protocol    = "udp"
    cidr_blocks = ["169.254.169.123/32"]
  }

  tags = local.common_tags
}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "jenkins" {
  name               = "${local.name}-controller"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
  tags               = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.jenkins.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "jenkins" {
  name = "${local.name}-profile"
  role = aws_iam_role.jenkins.name
  tags = local.common_tags
}

resource "aws_instance" "jenkins" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = data.terraform_remote_state.network.outputs.private_subnet_ids[0]
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.jenkins.id]
  iam_instance_profile        = aws_iam_instance_profile.jenkins.name
  user_data = templatefile("${path.module}/user_data.sh", {
    jenkins_casc_b64 = base64encode(file("${path.module}/jenkins.yaml"))
  })

  # Bootstrap changes are applied by deliberate replacement, not silently.
  user_data_replace_on_change = false

  disable_api_termination = true
  monitoring              = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_gb
    encrypted             = true
    delete_on_termination = false

    tags = merge(local.common_tags, {
      Name  = "${local.name}-root"
      Owner = "delightsome"
    })
  }

  tags = merge(local.common_tags, {
    Backup = "daily"
  })

  lifecycle {
    ignore_changes = [ami]
  }
}

data "aws_iam_policy_document" "backup_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["backup.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "backup" {
  name               = "${local.name}-backup"
  assume_role_policy = data.aws_iam_policy_document.backup_assume_role.json
  tags               = local.common_tags
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_role_policy_attachment" "restore" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores"
}

resource "aws_backup_vault" "jenkins" {
  name = "${local.name}-vault"
  tags = local.common_tags
}

resource "aws_backup_plan" "jenkins" {
  name = "${local.name}-daily"

  rule {
    rule_name         = "daily-0200-utc"
    target_vault_name = aws_backup_vault.jenkins.name
    schedule          = "cron(0 2 * * ? *)"
    start_window      = 60
    completion_window = 180

    lifecycle {
      delete_after = var.backup_retention_days
    }

    recovery_point_tags = {
      Name  = "${local.name}-recovery-point"
      Owner = "delightsome"
    }
  }

  tags = local.common_tags
}

resource "aws_backup_selection" "jenkins" {
  name         = "${local.name}-instance"
  plan_id      = aws_backup_plan.jenkins.id
  iam_role_arn = aws_iam_role.backup.arn
  resources    = [aws_instance.jenkins.arn]
}
