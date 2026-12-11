output "rds_instance_id" {
  description = "Staging RDS MySQL instance identifier"
  value       = aws_db_instance.bankapp.identifier
}

output "rds_endpoint" {
  description = "Staging RDS connection endpoint (host:port)"
  value       = aws_db_instance.bankapp.endpoint
}

output "rds_address" {
  description = "Staging RDS hostname"
  value       = aws_db_instance.bankapp.address
}

output "rds_port" {
  description = "Staging RDS MySQL port"
  value       = aws_db_instance.bankapp.port
}

output "rds_multi_az" {
  description = "Whether Multi-AZ deployment is enabled"
  value       = aws_db_instance.bankapp.multi_az
}

output "rds_availability_zone" {
  description = "Primary Availability Zone of the staging RDS instance"
  value       = aws_db_instance.bankapp.availability_zone
}

output "rds_security_group_id" {
  description = "Security group ID attached to staging BankApp RDS"
  value       = aws_security_group.rds.id
}

output "db_credentials_secret_arn" {
  description = "Secrets Manager ARN storing staging BankApp DB connection details"
  value       = aws_secretsmanager_secret.db_credentials.arn
}

output "db_credentials_secret_name" {
  description = "Secrets Manager name storing staging BankApp DB connection details"
  value       = aws_secretsmanager_secret.db_credentials.name
}
