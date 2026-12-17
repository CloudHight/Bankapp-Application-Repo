variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-west-3"
}

variable "environment" {
  description = "Environment name, used in names and tags so staging never clashes with prod"
  type        = string
  default     = "staging"
}

variable "docker_instance_type" {
  description = "Staging Docker host EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  type    = string
  default = "team11-keypair"
}

variable "docker_server_name" {
  type    = string
  default = "team11-staging-docker-server"
}

# Created by terraform/app-iam: may read ONLY the staging DB secret. Apply app-iam first.
variable "docker_instance_profile_name" {
  type    = string
  default = "team11-bankapp-app-staging-profile"
}
