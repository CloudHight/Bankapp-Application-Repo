#!/bin/bash
# Reads the BankApp DB secret from Secrets Manager and writes it to an env file.
# Runs on the app server at startup. No passwords are stored in code or in Git.
set -euo pipefail

SECRET_NAME="team11/rds/bankapp-credentials"
REGION="eu-west-3"
ENV_FILE="/etc/bankapp/db.env"

# Get the secret using the server's IAM role (no keys needed)
SECRET=$(aws secretsmanager get-secret-value \
  --secret-id "$SECRET_NAME" \
  --region "$REGION" \
  --query SecretString \
  --output text)

mkdir -p /etc/bankapp

# Write only what the app needs (application-prod.yml reads these)
cat > "$ENV_FILE" <<ENV
DB_URL=$(echo "$SECRET" | jq -r .jdbc_url)?sslMode=REQUIRED
DB_URL="$(echo "$SECRET" | jq -r .jdbc_url)?sslMode=VERIFY_IDENTITY&trustCertificateKeyStoreUrl=file:$TRUSTSTORE&trustCertificateKeyStoreType=PKCS12&trustCertificateKeyStorePassword=$TS_PASS"
DB_USERNAME=$(echo "$SECRET" | jq -r .username)
DB_PASSWORD=$(echo "$SECRET" | jq -r .password)
ENV

# Only root can read the file
chmod 600 "$ENV_FILE"
echo "DB credentials loaded into $ENV_FILE"
