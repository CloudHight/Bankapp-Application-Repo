variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-3"
}

variable "aws_profile" {
  description = "AWS CLI profile name"
  type        = string
  default     = "default"
}

variable "vpc_id" {
  description = "Existing VPC ID"
  type        = string
}

variable "private_subnet_name" {
  description = "Name tag of the existing private subnet for the SonarQube EC2 instance"
  type        = string
  default     = "19thoct-private-subnet-1"
}

variable "public_subnet_names" {
  description = "Name tags of existing public subnets for the ALB"
  type        = list(string)
  default     = ["19thoct-public-subnet-1", "19thoct-public-subnet-2"]
}

variable "sonarqube_sg_id" {
  description = "Existing security group ID for the SonarQube EC2 instance"
  type        = string
}

variable "sonarqube_alb_sg_id" {
  description = "Existing security group ID for the SonarQube ALB"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for SonarQube"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  description = "Optional EC2 key pair name"
  type        = string
  default     = ""
}