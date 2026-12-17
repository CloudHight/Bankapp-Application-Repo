# Read Kachi's RDS outputs to get the DB secret ARN
data "terraform_remote_state" "rds" {
  backend = "s3"
  config = {
    bucket  = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key     = "team11/rds/terraform.tfstate"
    region  = "eu-west-3"
    profile = "team11"
  }
}

# Role that the BankApp app servers will use
resource "aws_iam_role" "app" {
  name = "team11-bankapp-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Least privilege: read ONLY the BankApp DB secret
resource "aws_iam_role_policy" "read_db_secret" {
  name = "team11-bankapp-read-db-secret"
  role = aws_iam_role.app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = data.terraform_remote_state.rds.outputs.db_credentials_secret_arn
    }]
  })
}

# Access to the servers through SSM, without SSH
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance profile that Peter attaches to the launch template
resource "aws_iam_instance_profile" "app" {
  name = "team11-bankapp-app-profile"
  role = aws_iam_role.app.name
}


# Read Kachi's staging RDS outputs to get the staging DB secret ARN
data "terraform_remote_state" "rds_staging" {
  backend = "s3"
  config = {
    bucket  = "team11-digital-banking-tfstate-275755767148-eu-west-3"
    key     = "team11/staging/rds/terraform.tfstate"
    region  = "eu-west-3"
    profile = "team11"
  }
}

# Role for the staging app servers
resource "aws_iam_role" "app_staging" {
  name = "team11-bankapp-app-staging-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Least privilege: staging can read ONLY the staging DB secret
resource "aws_iam_role_policy" "read_staging_db_secret" {
  name = "team11-bankapp-read-staging-db-secret"
  role = aws_iam_role.app_staging.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = data.terraform_remote_state.rds_staging.outputs.db_credentials_secret_arn
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_staging" {
  role       = aws_iam_role.app_staging.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "app_staging" {
  name = "team11-bankapp-app-staging-profile"
  role = aws_iam_role.app_staging.name
}