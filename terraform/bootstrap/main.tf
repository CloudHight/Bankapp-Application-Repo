# Identify the Team 11 AWS account
data "aws_caller_identity" "current" {}

# Create the shared Terraform state bucket
resource "aws_s3_bucket" "terraform_state" {
  bucket = "team11-digital-banking-tfstate-${data.aws_caller_identity.current.account_id}-eu-west-3"

  tags = {
    Name      = "team11-digital-banking-terraform-state"
    Project   = "Digital Banking Application"
    Team      = "Team 11"
    ManagedBy = "Terraform"
  }
}

# Enable bucket versioning
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Enable server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Block public access
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "state_bucket_name" {
  description = "Shared S3 bucket for Team 11 Terraform state"
  value       = aws_s3_bucket.terraform_state.id
}
