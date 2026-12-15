
# Get the current AWS account ID
data "aws_caller_identity" "current" {}

# Allow EC2 instances to assume this role
data "aws_iam_policy_document" "nexus_assume_role" {
  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRole"
    ]

    principals {
      type = "Service"

      identifiers = [
        "ec2.amazonaws.com"
      ]
    }
  }
}

# Create the Nexus EC2 IAM role
resource "aws_iam_role" "nexus" {
  name = "nexus-secrets-manager-role"

  assume_role_policy = data.aws_iam_policy_document.nexus_assume_role.json

  tags = {
    Name        = "nexus-secrets-manager-role"
    Environment = "infrastructure"
  }
}


# Define Nexus Secrets Manager permissions
data "aws_iam_policy_document" "nexus_secrets_policy" {
  statement {
    effect = "Allow"

    actions = [
      "secretsmanager:GetSecretValue"
    ]

    resources = [
      "arn:aws:secretsmanager:eu-west-3:${data.aws_caller_identity.current.account_id}:secret:nexus/admin-*",

      "arn:aws:secretsmanager:eu-west-3:${data.aws_caller_identity.current.account_id}:secret:nexus/jenkins-*",

      "arn:aws:secretsmanager:eu-west-3:${data.aws_caller_identity.current.account_id}:secret:nexus/docker-pull-*"
    ]
  }
}

# Create the IAM permissions policy
resource "aws_iam_policy" "nexus_secrets_policy" {
  name        = "nexus-secrets-manager-readonly"
  description = "Allow Nexus EC2 to read only its three Secrets Manager secrets"

  policy = data.aws_iam_policy_document.nexus_secrets_policy.json
}

# Attach the policy to the Nexus IAM role
resource "aws_iam_role_policy_attachment" "nexus_secrets_attachment" {
  role       = aws_iam_role.nexus.name
  policy_arn = aws_iam_policy.nexus_secrets_policy.arn
}


# Create an EC2 instance profile for Nexus
resource "aws_iam_instance_profile" "nexus" {
  name = "nexus-instance-profile"

  role = aws_iam_role.nexus.name
}
