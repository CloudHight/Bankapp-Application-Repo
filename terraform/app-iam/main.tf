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
