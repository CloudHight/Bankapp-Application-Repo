output "sonarqube_url" {
  description = "ALB URL for SonarQube"
  value       = "http://${aws_lb.sonarqube.dns_name}"
}

output "sonarqube_private_ip" {
  description = "Private IP of the SonarQube EC2 instance"
  value       = aws_instance.sonarqube.private_ip
}

output "db_password_secret_arn" {
  description = "Secrets Manager ARN storing the SonarQube database password"
  value       = aws_secretsmanager_secret.sonarqube_db.arn
}

output "jenkins_token_secret_arn" {
  description = "Secrets Manager ARN storing the SonarQube token for Jenkins"
  value       = aws_secretsmanager_secret.sonarqube_jenkins_token.arn
}