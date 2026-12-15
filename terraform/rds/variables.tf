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
  description = "Initial BankApp database name"
  type        = string
  default     = "bankapp"
}

variable "db_username" {
  description = "Master username for BankApp database"
  type        = string
  default     = "bankapp_admin"
}

variable "db_engine_version" {
  description = "MySQL engine version"
  type        = string
  default     = "8.4"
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
  description = "Temporarily allow MySQL access from Bastion SG for DB verification"
  type        = bool
  default     = false
}

variable "alarm_email" {
  description = "Optional email address to subscribe to RDS CloudWatch alert notifications"
  type        = string
  default     = "Kachi.Henry.Leo@gmail.com"
}

variable "cpu_alarm_threshold" {
  description = "CPU utilization percentage threshold for RDS CloudWatch alarm"
  type        = number
  default     = 80
}

variable "free_storage_alarm_bytes" {
  description = "Minimum free storage space in bytes before triggering RDS alarm (default 2 GiB)"
  type        = number
  default     = 2147483648
}

variable "freeable_memory_alarm_bytes" {
  description = "Minimum freeable memory in bytes before triggering RDS alarm (default 512 MiB for db.t3.medium)"
  type        = number
  default     = 536870912
}

variable "connections_alarm_threshold" {
  description = "Maximum active database connections before triggering RDS alarm"
  type        = number
  default     = 100
}

variable "write_latency_alarm_threshold" {
  description = "Maximum average write latency in seconds before triggering RDS alarm (default 0.02s = 20ms)"
  type        = number
  default     = 0.02
}
