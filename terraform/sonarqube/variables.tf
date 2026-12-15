variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-3"
}

variable "aws_profile" {
  description = "AWS CLI profile name"
  type        = string
  default     = "team11"
}

variable "instance_type" {
  description = "EC2 instance type for SonarQube"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  description = "EC2 key pair name"
  type        = string
  default     = "team11-keypair"
}

variable "dns_ssl_tfstate_bucket" {
  description = "S3 bucket storing the dns-ssl Terraform remote state"
  type        = string
  default     = "team11-digital-banking-tfstate-275755767148-eu-west-3"
}

variable "dns_ssl_tfstate_key" {
  description = "State key for the dns-ssl Terraform configuration"
  type        = string
  default     = "team11/dns-ssl/terraform.tfstate"
}

