
variable "aws_region" {
  description = "AWS region for Team 11 infrastructure"
  type        = string
  default     = "eu-west-3"
}

variable "project_name" {
  description = "Project identifier used for resource naming"
  type        = string
  default     = "team11-digital-banking"
}

variable "vpc_cidr" {
  description = "CIDR range for the shared Team 11 VPC"
  type        = string
  default     = "10.11.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR ranges for the two public subnets"
  type        = list(string)
  default     = ["10.11.1.0/24", "10.11.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR ranges for the two private subnets"
  type        = list(string)
  default     = ["10.11.11.0/24", "10.11.12.0/24"]
}

variable "bastion_ssh_cidr" {
  description = "Trusted public IP range allowed to SSH into the bastion"
  type        = string
}

