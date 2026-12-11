output "ansible_instance_id" {
  description = "Use with: aws ssm start-session --target <id>"
  value       = aws_instance.ansible.id
}

output "ansible_private_ip" {
  description = "Ansible server private IP"
  value       = aws_instance.ansible.private_ip
}

output "ansible_security_group_id" {
  description = "SSH from this group"
  value       = aws_security_group.ansible.id
}

output "ansible_role_name" {
  description = "IAM Ansible server"
  value       = aws_iam_role.ansible.name
}
