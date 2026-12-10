resource "random_password" "db_password" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "${var.project_prefix}/rds/bankapp-credentials"
  description             = "Database credentials and connection metadata for BankApp RDS PostgreSQL"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    engine   = "postgres"
    host     = aws_db_instance.bankapp.address
    port     = aws_db_instance.bankapp.port
    dbname   = var.db_name
    username = var.db_username
    password = random_password.db_password.result
    jdbc_url = "jdbc:postgresql://${aws_db_instance.bankapp.address}:${aws_db_instance.bankapp.port}/${var.db_name}"
  })
}

resource "aws_db_subnet_group" "bankapp" {
  name        = "${var.project_prefix}-bankapp-db-subnet-group"
  description = "Private subnets across AZs for Team 11 BankApp RDS Multi-AZ"
  subnet_ids  = data.terraform_remote_state.network.outputs.private_subnet_ids

  tags = {
    Name = "${var.project_prefix}-bankapp-db-subnet-group"
  }
}

resource "aws_security_group" "rds" {
  name        = "${var.project_prefix}-bankapp-rds-sg"
  description = "Allow PostgreSQL access only from BankApp application security group"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  ingress {
    description     = "PostgreSQL from BankApp application security group"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [data.terraform_remote_state.network.outputs.application_security_group_id]
  }

  dynamic "ingress" {
    for_each = var.allow_bastion_access ? [1] : []
    content {
      description     = "Temporary PostgreSQL access from Bastion for connectivity testing"
      from_port       = 5432
      to_port         = 5432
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
    Name = "${var.project_prefix}-bankapp-rds-sg"
  }
}

resource "aws_db_parameter_group" "bankapp" {
  name   = "${var.project_prefix}-bankapp-pg16-params"
  family = "postgres16"

  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }
}

resource "aws_db_instance" "bankapp" {
  identifier                  = "${var.project_prefix}-bankapp-db"
  engine                      = "postgres"
  engine_version              = var.db_engine_version
  instance_class              = var.db_instance_class
  allocated_storage           = var.allocated_storage
  max_allocated_storage       = var.max_allocated_storage
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = var.db_name
  username                    = var.db_username
  password                    = random_password.db_password.result
  port                        = 5432
  multi_az                    = true
  publicly_accessible         = false
  db_subnet_group_name        = aws_db_subnet_group.bankapp.name
  vpc_security_group_ids      = [aws_security_group.rds.id]
  parameter_group_name        = aws_db_parameter_group.bankapp.name
  backup_retention_period     = var.backup_retention_period
  backup_window               = "02:00-03:00"
  maintenance_window          = "sun:03:30-sun:04:30"
  deletion_protection         = false
  skip_final_snapshot         = false
  final_snapshot_identifier   = "${var.project_prefix}-bankapp-final-snapshot"
  copy_tags_to_snapshot       = true
  auto_minor_version_upgrade  = true

  tags = {
    Name = "${var.project_prefix}-bankapp-db"
  }
}