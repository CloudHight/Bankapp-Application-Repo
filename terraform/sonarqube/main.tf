data "aws_ami" "ubuntu_2204" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_subnet" "private" {
  vpc_id = var.vpc_id
  filter {
    name   = "tag:Name"
    values = [var.private_subnet_name]
  }
}

data "aws_subnet" "public_1" {
  vpc_id = var.vpc_id
  filter {
    name   = "tag:Name"
    values = [var.public_subnet_names[0]]
  }
}

data "aws_subnet" "public_2" {
  vpc_id = var.vpc_id
  filter {
    name   = "tag:Name"
    values = [var.public_subnet_names[1]]
  }
}

resource "random_password" "db_password" {
  length  = 24
  special = false
}

resource "aws_secretsmanager_secret" "sonarqube_db" {
  name                    = "19thoct/sonarqube/db-password"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "sonarqube_db" {
  secret_id     = aws_secretsmanager_secret.sonarqube_db.id
  secret_string = random_password.db_password.result
}

resource "aws_instance" "sonarqube" {
  ami                         = data.aws_ami.ubuntu_2204.id
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnet.private.id
  vpc_security_group_ids      = [var.sonarqube_sg_id]
  key_name                    = var.key_name != "" ? var.key_name : null
  associate_public_ip_address = false

  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = templatefile("${path.module}/bootstrap.sh", {
    db_password = random_password.db_password.result
  })

  tags = {
    Name   = "19thoct-sonarqube-server"
    Backup = "daily"
  }

  depends_on = [aws_secretsmanager_secret_version.sonarqube_db]
}

resource "aws_lb" "sonarqube" {
  name               = "19thoct-sonarqube-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.sonarqube_alb_sg_id]
  subnets            = [data.aws_subnet.public_1.id, data.aws_subnet.public_2.id]
}

resource "aws_lb_target_group" "sonarqube" {
  name     = "19thoct-sonarqube-tg"
  port     = 9000
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/api/system/status"
    port                = "9000"
    healthy_threshold   = 2
    unhealthy_threshold = 5
    timeout             = 10
    interval            = 30
    matcher             = "200"
  }
}

resource "aws_lb_target_group_attachment" "sonarqube" {
  target_group_arn = aws_lb_target_group.sonarqube.arn
  target_id        = aws_instance.sonarqube.id
  port             = 9000
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.sonarqube.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.sonarqube.arn
  }
}

resource "aws_iam_role" "backup" {
  name = "19thoct-sonarqube-backup-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "backup.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_backup_vault" "sonarqube" {
  name = "19thoct-sonarqube-vault"
}

resource "aws_backup_plan" "sonarqube" {
  name = "19thoct-sonarqube-daily-backup"

  rule {
    rule_name         = "daily-snapshot"
    target_vault_name = aws_backup_vault.sonarqube.name
    schedule          = "cron(0 2 * * ? *)"

    lifecycle {
      delete_after = 14
    }
  }
}

resource "aws_backup_selection" "sonarqube" {
  iam_role_arn = aws_iam_role.backup.arn
  name         = "19thoct-sonarqube-selection"
  plan_id      = aws_backup_plan.sonarqube.id
  resources    = [aws_instance.sonarqube.arn]
}

resource "aws_secretsmanager_secret" "sonarqube_jenkins_token" {
  name                    = "19thoct/sonarqube/jenkins-token"
  recovery_window_in_days = 7
}

resource "aws_iam_role" "sonarqube_bootstrap" {
  name = "19thoct-sonarqube-bootstrap-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "sonarqube_write_jenkins_token" {
  name = "19thoct-sonarqube-write-jenkins-token"
  role = aws_iam_role.sonarqube_bootstrap.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:PutSecretValue", "secretsmanager:GetSecretValue"]
      Resource = aws_secretsmanager_secret.sonarqube_jenkins_token.arn
    }]
  })
}

resource "aws_iam_instance_profile" "sonarqube_bootstrap" {
  name = "19thoct-sonarqube-bootstrap-profile"
  role = aws_iam_role.sonarqube_bootstrap.name
}