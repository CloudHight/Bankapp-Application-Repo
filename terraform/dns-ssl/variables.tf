
variable "domain_name" {
  description = "Team 11 DNS hosted zone name"
  type        = string
  default     = "bankapp-team11.everythingops.io"
}

variable "parent_zone_id" {
  description = "Hosted zone ID of the shared everythingops.io domain"
  type        = string
  default     = "Z03461702SMK35VTE8B67"
}

variable "bankapp_alb" {
  description = "BankApp ALB DNS name and canonical hosted zone ID"

  type = object({
    dns_name                 = string
    canonical_hosted_zone_id = string
  })

  default = null
}

variable "sonarqube_alb" {
  description = "SonarQube ALB DNS name and canonical hosted zone ID"

  type = object({
    dns_name                 = string
    canonical_hosted_zone_id = string
  })

  default = null
}
