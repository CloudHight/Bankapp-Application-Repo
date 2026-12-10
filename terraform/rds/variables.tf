variable "aws_region" {
  description = "AWS region for RDS deployment"
  type        = string
  default     = "eu-west-3"
}

variable "project_prefix" {
  description = "Naming prefix for Team 11 resources"
  type        = string
  default     = "team11"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "prod"
}

variable "db_name" {
  description = "Initial BankApp PostgreSQL database name"
  type        = string
  default     = "bankapp"
}

variable "db_username" {
  description = "Master username for BankApp PostgreSQL"
  type        = string
  default     = "bankapp_admin"
}

variable "db_engine_version" {
  description = "PostgreSQL engine version"
  type        = string
  default     = "16.16"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.medium"
}

variable "allocated_storage" {
  description = "Initial allocated storage in GiB"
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
  description = "Temporarily allow PostgreSQL access from Bastion SG for DB verification"
  type        = bool
  default     = false
}