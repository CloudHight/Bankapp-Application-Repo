variable "aws_region" {
  description = "AWS region for the Jenkins controller."
  type        = string
  default     = "eu-west-3"
}

variable "expected_account_id" {
  description = "AWS account in which this configuration is allowed to run."
  type        = string
  default     = "275755767148"
}

variable "vpc_id" {
  description = "Existing Team11 VPC."
  type        = string
  default     = "vpc-0b1841fc77b1c66ec"
}

variable "private_subnet_id" {
  description = "Private subnet with outbound access through the Team11 NAT gateway."
  type        = string
  default     = "subnet-0b9558825fcc82938" # eu-west-3a
}

variable "ami_id" {
  description = "Pinned Ubuntu 24.04 LTS AMI. Update deliberately after reviewing a plan."
  type        = string
  default     = "ami-0f068e5185999b441"

  validation {
    condition     = can(regex("^ami-[0-9a-f]+$", var.ami_id))
    error_message = "ami_id must be a valid AMI identifier."
  }
}

variable "instance_type" {
  description = "Controller size. t3.medium provides 2 vCPUs and 4 GiB RAM."
  type        = string
  default     = "t3.medium"

  validation {
    condition     = contains(["t3.medium", "t3.large"], var.instance_type)
    error_message = "Use t3.medium for the lean baseline or t3.large for heavier parallel builds."
  }
}

variable "root_volume_gb" {
  description = "Encrypted root volume size for Jenkins home, workspaces, and caches."
  type        = number
  default     = 50

  validation {
    condition     = var.root_volume_gb >= 30 && var.root_volume_gb <= 200
    error_message = "Root volume must be between 30 and 200 GiB."
  }
}

variable "backup_retention_days" {
  description = "Number of days to retain daily AWS Backup recovery points."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 35
    error_message = "Backup retention must be between 1 and 35 days."
  }
}
