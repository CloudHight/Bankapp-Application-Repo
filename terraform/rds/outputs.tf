output "rds_instance_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.bankapp.identifier
}

output "rds_endpoint" {
  description = "RDS connection endpoint (host:port)"
  value       = aws_db_instance.bankapp.endpoint
}

output "rds_address" {
  description = "RDS hostname"
  value       = aws_db_instance.bankapp.address
}

output "rds_port" {
  description = "RDS database port"
  value       = aws_db_instance.bankapp.port
}

output "rds_multi_az" {
  description = "Whether Multi-AZ deployment is enabled"
  value       = aws_db_instance.bankapp.multi_az
}

output "rds_availability_zone" {
  description = "Primary Availability Zone of the RDS instance"
  value       = aws_db_instance.bankapp.availability_zone
}

output "rds_security_group_id" {
  description = "Security group ID attached to BankApp RDS"
  value       = aws_security_group.rds.id
}

output "db_credentials_secret_arn" {
  description = "Secrets Manager ARN storing BankApp DB connection details"
  value       = aws_secretsmanager_secret.db_credentials.arn
}

output "db_credentials_secret_name" {
  description = "Secrets Manager name storing BankApp DB connection details"
  value       = aws_secretsmanager_secret.db_credentials.name
}

output "rds_alerts_sns_topic_arn" {
  description = "SNS topic ARN for BankApp RDS CloudWatch alarms"
  value       = aws_sns_topic.rds_alerts.arn
}