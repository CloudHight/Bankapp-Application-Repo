output "docker_instance_id" {
  description = "Use with: aws ssm start-session --target <id>"
  value       = aws_instance.docker_host.id
}

output "docker_private_ip" {
  description = "Staging app on port 8080"
  value       = aws_instance.docker_host.private_ip
}

output "docker_security_group_id" {
  description = "Can be allowed into the staging RDS security group on 3306"
  value       = aws_security_group.docker.id
}
