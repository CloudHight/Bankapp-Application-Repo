#!/bin/bash
# BankApp app server startup script (DBA-37).
# Installs Docker, loads the DB secret with the server's IAM role, and runs the app on port 8080.
# Rendered by Terraform templatefile(): Terraform placeholders are substituted; Bash variables remain intact.
set -euo pipefail
exec > /var/log/bankapp-userdata.log 2>&1

REGION="${region}"
IMAGE="${image}"
DB_SECRET_ID="${db_secret_id}"

# 1. Install Docker, jq and the AWS CLI (works on Amazon Linux and Ubuntu)
if command -v dnf >/dev/null 2>&1; then
  dnf install -y docker jq
else
  apt-get update -y
  apt-get install -y docker.io jq
  command -v aws >/dev/null 2>&1 || snap install aws-cli --classic
fi
systemctl enable --now docker

# 2. Read the DB secret with the server's IAM role (no passwords in code or in the image)
SECRET=$(aws secretsmanager get-secret-value --secret-id "$DB_SECRET_ID" --region "$REGION" --query SecretString --output text)
mkdir -p /etc/bankapp
cat > /etc/bankapp/app.env <<ENV
DB_URL=$(echo "$SECRET" | jq -r .jdbc_url)?sslMode=REQUIRED
DB_USERNAME=$(echo "$SECRET" | jq -r .username)
DB_PASSWORD=$(echo "$SECRET" | jq -r .password)
ACTUATOR_USERNAME=monitor
ACTUATOR_PASSWORD=$(openssl rand -hex 16)
ENV
chmod 600 /etc/bankapp/app.env
unset SECRET

# 3. Log in to ECR with the IAM role (no stored registry password)
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$${IMAGE%%/*}"

# 4. Run the app; Docker restarts it automatically if it stops
docker pull "$IMAGE"
docker run -d --name bankapp --restart unless-stopped \
  --env-file /etc/bankapp/app.env -p 8080:8080 "$IMAGE"
