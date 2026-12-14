
output "team11_hosted_zone_id" {
  description = "ID of Team 11's Route 53 hosted zone"
  value       = aws_route53_zone.team11.zone_id
}

output "team11_name_servers" {
  description = "Nameservers assigned to Team 11's hosted zone"
  value       = aws_route53_zone.team11.name_servers
}

output "acm_certificate_arn" {
  description = "ARN of Team 11 wildcard ACM certificate"
  value       = aws_acm_certificate.wildcard.arn
}


output "bankapp_alias_fqdn" {
  description = "BankApp DNS Alias record"
  value       = try(aws_route53_record.bankapp_alias[0].fqdn, null)
}

output "sonarqube_alias_fqdn" {
  description = "SonarQube DNS Alias record"
  value       = try(aws_route53_record.sonarqube_alias[0].fqdn, null)
}