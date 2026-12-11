locals {
  name_prefix = "${var.project_prefix}-${var.environment}-bankapp"
}

resource "random_password" "db_password" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "${var.project_prefix}/${var.environment}/rds/bankapp-credentials"
  description             = "Database credentials and connection metadata for BankApp ${var.environment} RDS MySQL"
  recovery_window_in_days = 7

  tags = {
    Name = "${local.name_prefix}-db-credentials"
  }
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    engine   = "mysql"
    host     = aws_db_instance.bankapp.address
    port     = aws_db_instance.bankapp.port
    dbname   = var.db_name
    username = var.db_username
    password = random_password.db_password.result
    jdbc_url = "jdbc:mysql://${aws_db_instance.bankapp.address}:${aws_db_instance.bankapp.port}/${var.db_name}?useSSL=true&requireSSL=true"
  })
}

resource "aws_db_subnet_group" "bankapp" {
  name        = "${local.name_prefix}-db-subnet-group"
  description = "Private subnets across AZs for Team 11 BankApp ${var.environment} RDS MySQL"
  subnet_ids  = data.terraform_remote_state.network.outputs.private_subnet_ids

  tags = {
    Name = "${local.name_prefix}-db-subnet-group"
  }
}

resource "aws_security_group" "rds" {
  name        = "${local.name_prefix}-rds-sg"
  description = "Allow MySQL port 3306 only from approved BankApp ${var.environment} application resources"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  ingress {
    description     = "MySQL 3306 from BankApp application security group"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [data.terraform_remote_state.network.outputs.application_security_group_id]
  }

  dynamic "ingress" {
    for_each = var.allow_bastion_access ? [1] : []
    content {
      description     = "Temporary MySQL 3306 access from Bastion for staging verification"
      from_port       = 3306
      to_port         = 3306
      protocol        = "tcp"
      security_groups = [data.terraform_remote_state.network.outputs.bastion_security_group_id]
    }
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-rds-sg"
  }
}

resource "aws_db_parameter_group" "bankapp" {
  name   = "${local.name_prefix}-mysql8-4-params"
  family = "mysql8.4"

  parameter {
    name  = "require_secure_transport"
    value = "1"
  }

  tags = {
    Name = "${local.name_prefix}-mysql8-4-params"
  }
}

resource "aws_db_instance" "bankapp" {
  identifier                 = "${local.name_prefix}-db"
  engine                     = "mysql"
  engine_version             = var.db_engine_version
  instance_class             = var.db_instance_class
  allocated_storage          = var.allocated_storage
  max_allocated_storage      = var.max_allocated_storage
  storage_type               = "gp3"
  storage_encrypted          = true
  db_name                    = var.db_name
  username                   = var.db_username
  password                   = random_password.db_password.result
  port                       = 3306
  multi_az                   = false
  publicly_accessible        = false
  db_subnet_group_name       = aws_db_subnet_group.bankapp.name
  vpc_security_group_ids     = [aws_security_group.rds.id]
  parameter_group_name       = aws_db_parameter_group.bankapp.name
  backup_retention_period    = var.backup_retention_period
  backup_window              = "02:00-03:00"
  maintenance_window         = "sun:03:30-sun:04:30"
  deletion_protection        = false
  skip_final_snapshot        = false
  final_snapshot_identifier  = "${local.name_prefix}-final-snapshot"
  copy_tags_to_snapshot      = true
  auto_minor_version_upgrade = true

  tags = {
    Name = "${local.name_prefix}-db"
  }
}
