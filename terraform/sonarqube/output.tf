output "sonarqube_url" {
  description = "Public HTTP URL for the SonarQube Application Load Balancer"
  value       = "http://${aws_lb.sonarqube.dns_name}"
}

output "sonarqube_alb_dns_name" {
  description = "DNS name of the SonarQube Application Load Balancer"
  value       = aws_lb.sonarqube.dns_name
}

output "sonarqube_private_ip" {
  description = "Private IP address of the SonarQube EC2 instance (accessible via bastion)"
  value       = aws_instance.sonarqube.private_ip
}

output "sonarqube_instance_id" {
  description = "EC2 instance ID of the SonarQube server"
  value       = aws_instance.sonarqube.id
}

output "db_password_secret_arn" {
  description = "ARN of the Secrets Manager secret storing the SonarQube database password"
  value       = aws_secretsmanager_secret.sonarqube_db.arn
}

output "jenkins_token_secret_arn" {
  description = "ARN of the Secrets Manager secret storing the SonarQube Jenkins token"
  value       = aws_secretsmanager_secret.sonarqube_jenkins_token.arn
}

<<<<<<< HEAD

=======
output "sonarqube_alb_zone_id" {
  description = "Canonical hosted zone ID of the SonarQube Application Load Balancer"
  value       = aws_lb.sonarqube.zone_id
}
>>>>>>> 3f3a1048254d93c4ee353eba0e14349ff530c1f7
