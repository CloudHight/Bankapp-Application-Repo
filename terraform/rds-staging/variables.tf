variable "aws_region" {
  description = "AWS region for staging RDS deployment"
  type        = string
  default     = "eu-west-3"
}

variable "aws_profile" {
  description = "AWS CLI named profile used for authentication"
  type        = string
  default     = "team11"
}

variable "project_prefix" {
  description = "Naming prefix for Team 11 resources"
  type        = string
  default     = "team11"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "staging"
}

variable "jira_ticket" {
  description = "Jira ticket identifier applied via resource tags"
  type        = string
  default     = "DBA-52"
}

variable "owner_tag" {
  description = "Owner tag applied to provisioned resources"
  type        = string
  default     = "kachi"
}

variable "network_state_bucket" {
  description = "S3 bucket storing shared network Terraform state"
  type        = string
  default     = "team11-digital-banking-tfstate-275755767148-eu-west-3"
}

variable "network_state_key" {
  description = "S3 state key for shared network infrastructure"
  type        = string
  default     = "team11/network/terraform.tfstate"
}

variable "db_name" {
  description = "Initial BankApp MySQL database name for staging"
  type        = string
  default     = "bankapp"
}

variable "db_username" {
  description = "Master username for BankApp staging MySQL"
  type        = string
  default     = "bankapp_admin"
}

variable "db_engine_version" {
  description = "MySQL engine version for staging RDS"
  type        = string
  default     = "8.4"
}

variable "db_instance_class" {
  description = "RDS instance class for staging"
  type        = string
  default     = "db.t3.medium"
}

variable "allocated_storage" {
  description = "Initial allocated gp3 storage in GiB"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum storage autoscaling limit in GiB"
  type        = number
  default     = 100
}

variable "backup_retention_period" {
  description = "Automated backup retention period in days"
  type        = number
  default     = 7
}

variable "allow_bastion_access" {
  description = "Temporarily allow MySQL port 3306 access from Bastion SG for verification"
  type        = bool
  default     = false
}
