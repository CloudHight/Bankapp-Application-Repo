output "instance_id" {
  description = "Jenkins controller EC2 instance ID."
  value       = aws_instance.jenkins.id
}

output "private_ip" {
  description = "Private address; there is intentionally no public address."
  value       = aws_instance.jenkins.private_ip
}

output "security_group_id" {
  description = "Security group with no inbound rules."
  value       = aws_security_group.jenkins.id
}

output "iam_role_name" {
  description = "Instance role used for Session Manager and BankApp deployment operations."
  value       = aws_iam_role.jenkins.name
}

output "backup_vault_name" {
  description = "AWS Backup vault containing daily recovery points."
  value       = aws_backup_vault.jenkins.name
}

output "ssm_shell_command" {
  description = "Open an administrative shell without SSH."
  value       = "AWS_PROFILE=team11 aws ssm start-session --target ${aws_instance.jenkins.id} --region ${var.aws_region}"
}

output "jenkins_ui_tunnel_command" {
  description = "Forward Jenkins to http://localhost:8080 without exposing it publicly."
  value       = "AWS_PROFILE=team11 aws ssm start-session --target ${aws_instance.jenkins.id} --region ${var.aws_region} --document-name AWS-StartPortForwardingSession --parameters '{\"portNumber\":[\"8080\"],\"localPortNumber\":[\"8080\"]}'"
}
