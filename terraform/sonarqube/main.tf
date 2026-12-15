############################################
# Shared network (owned by Eno's network stack)
############################################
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
  vpc_id            = data.terraform_remote_state.network.outputs.vpc_id
  private_subnet_id = data.terraform_remote_state.network.outputs.private_subnet_ids[0]
  public_subnet_ids = slice(data.terraform_remote_state.network.outputs.public_subnet_ids, 0, 2)
  bastion_sg_id     = data.terraform_remote_state.network.outputs.bastion_security_group_id
}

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

############################################
# Security groups (owned by this stack)
############################################
resource "aws_security_group" "alb" {
  name        = "team11-sonarqube-alb-sg"
  description = "SonarQube ALB"
  vpc_id      = local.vpc_id

  tags = {
    Name = "team11-sonarqube-alb-sg"
  }
}

resource "aws_security_group" "sonarqube" {
  name        = "team11-sonarqube-sg"
  description = "SonarQube EC2 instance"
  vpc_id      = local.vpc_id

  tags = {
    Name = "team11-sonarqube-sg"
  }
}

# ALB: HTTP and HTTPS in from the internet, 9000 out to the SonarQube instance only
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_sonarqube" {
  security_group_id            = aws_security_group.alb.id
  description                  = "To SonarQube on 9000"
  referenced_security_group_id = aws_security_group.sonarqube.id
  from_port                    = 9000
  to_port                      = 9000
  ip_protocol                  = "tcp"
}

# SonarQube: 9000 from the ALB only, SSH from the shared bastion only
resource "aws_vpc_security_group_ingress_rule" "sonarqube_from_alb" {
  security_group_id            = aws_security_group.sonarqube.id
  description                  = "SonarQube UI and health check from ALB"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 9000
  to_port                      = 9000
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "sonarqube_ssh_from_bastion" {
  security_group_id            = aws_security_group.sonarqube.id
  description                  = "SSH from bastion"
  referenced_security_group_id = local.bastion_sg_id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
}

# Outbound is required for apt, Docker repo and Docker Hub pulls (via NAT)
resource "aws_vpc_security_group_egress_rule" "sonarqube_all_out" {
  security_group_id = aws_security_group.sonarqube.id
  description       = "All outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

############################################
# Secrets
############################################
resource "random_password" "db_password" {
  length  = 24
  special = false
}

resource "aws_secretsmanager_secret" "sonarqube_db" {
  name                    = "team11/sonarqube/db-password"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "sonarqube_db" {
  secret_id     = aws_secretsmanager_secret.sonarqube_db.id
  secret_string = random_password.db_password.result
}

resource "random_password" "admin_password" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_secretsmanager_secret" "sonarqube_admin" {
  name                    = "team11/sonarqube/admin-password"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "sonarqube_admin" {
  secret_id     = aws_secretsmanager_secret.sonarqube_admin.id
  secret_string = random_password.admin_password.result
}

resource "aws_secretsmanager_secret" "sonarqube_jenkins_token" {
  name                    = "team11/sonarqube/jenkins-token"
  recovery_window_in_days = 7
}

############################################
# IAM for the instance
############################################
resource "aws_iam_role" "sonarqube_bootstrap" {
  name = "team11-sonarqube-bootstrap-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "sonarqube_secrets_access" {
  name = "team11-sonarqube-secrets-access"
  role = aws_iam_role.sonarqube_bootstrap.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.sonarqube_db.arn
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.sonarqube_admin.arn
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:PutSecretValue", "secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.sonarqube_jenkins_token.arn
      }
    ]
  })
}

resource "aws_iam_instance_profile" "sonarqube_bootstrap" {
  name = "team11-sonarqube-bootstrap-profile"
  role = aws_iam_role.sonarqube_bootstrap.name
}

############################################
# SonarQube EC2
############################################
resource "aws_instance" "sonarqube" {
  ami                         = data.aws_ami.ubuntu_2204.id
  instance_type               = var.instance_type
  subnet_id                   = local.private_subnet_id
  vpc_security_group_ids      = [aws_security_group.sonarqube.id]
  key_name                    = var.key_name != "" ? var.key_name : null
  iam_instance_profile        = aws_iam_instance_profile.sonarqube_bootstrap.name
  associate_public_ip_address = false

  # cloud-init only runs user_data once per instance, so a changed
  # bootstrap.sh must replace the instance to take effect
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required" # IMDSv2 only
  }

  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = templatefile("${path.module}/bootstrap.sh", {
    aws_region   = var.aws_region
    db_secret_id = aws_secretsmanager_secret.sonarqube_db.name
  })

  tags = {
    Name   = "team11-sonarqube-server"
    Backup = "daily"
  }

  depends_on = [
    aws_secretsmanager_secret_version.sonarqube_db,
    aws_secretsmanager_secret_version.sonarqube_admin,
    aws_iam_role_policy.sonarqube_secrets_access,
  ]
}

############################################
# DNS / SSL remote state & ALB
############################################
data "terraform_remote_state" "dns_ssl" {
  backend = "s3"
  config = {
    bucket  = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key     = "team11/dns-ssl/terraform.tfstate"
    region  = "eu-west-3"
    profile = "team11"
  }
}

resource "aws_lb" "sonarqube" {
  name               = "team11-sonarqube-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = local.public_subnet_ids
}

resource "aws_lb_target_group" "sonarqube" {
  name     = "team11-sonarqube-tg"
  port     = 9000
  protocol = "HTTP"
  vpc_id   = local.vpc_id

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

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.sonarqube.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = data.terraform_remote_state.dns_ssl.outputs.acm_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.sonarqube.arn
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.sonarqube.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

############################################
# Backup
############################################
resource "aws_iam_role" "backup" {
  name = "team11-sonarqube-backup-role"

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
  name = "team11-sonarqube-vault"
}

resource "aws_backup_plan" "sonarqube" {
  name = "team11-sonarqube-daily-backup"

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
  name         = "team11-sonarqube-selection"
  plan_id      = aws_backup_plan.sonarqube.id
  resources    = [aws_instance.sonarqube.arn]
}
