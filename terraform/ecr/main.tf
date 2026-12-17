# ECR repository for the BankApp image (DBA-37).
# Tags are immutable, so a released tag can never be overwritten (supports DBA-56).
terraform {
  backend "s3" {
    bucket       = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key          = "team11/ecr/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "team11"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region  = "eu-west-3"
  profile = "team11"

  default_tags {
    tags = {
      Project   = "BankApp"
      ManagedBy = "Terraform"
      Ticket    = "DBA-37"
    }
  }
}

resource "aws_ecr_repository" "bankapp" {
  name                 = "team11-bankapp"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

# The app servers' role may pull images (read-only)
resource "aws_iam_role_policy_attachment" "app_ecr_read" {
  role       = "team11-bankapp-app-role"
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

output "repository_url" {
  value = aws_ecr_repository.bankapp.repository_url
}
