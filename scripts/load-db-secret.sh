#!/bin/bash
# Reads the BankApp DB secret from Secrets Manager and writes it to an env file.
# Runs on the app server at startup. No passwords are stored in code or in Git.
# TLS: verifies the RDS certificate and hostname (sslMode=VERIFY_IDENTITY).
#



# Default is prod; for staging run:
#   SECRET_NAME=team11/staging/rds/bankapp-credentials ./new_load-db-secret.sh

set -euo pipefail
umask 077   # every file this script creates is readable by root only

SECRET_NAME="${SECRET_NAME:-team11/rds/bankapp-credentials}"
REGION="eu-west-3"
ENV_FILE="/etc/bankapp/db.env"
TRUSTSTORE="/etc/bankapp/rds-truststore.p12"
CA_BUNDLE="/etc/bankapp/rds-global-bundle.pem"

mkdir -p /etc/bankapp

# 1. Get the secret using the server's IAM role (no keys needed)
SECRET=$(aws secretsmanager get-secret-value \
  --secret-id "$SECRET_NAME" \
  --region "$REGION" \
  --query SecretString \
  --output text)

# 2. Build a Java truststore with the Amazon RDS CA certificates
curl -fsSL https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem -o "$CA_BUNDLE"

TS_PASS=$(openssl rand -hex 16)
rm -f "$TRUSTSTORE"

TMP_DIR=$(mktemp -d)
csplit -s -z -f "$TMP_DIR/cert-" "$CA_BUNDLE" '/-----BEGIN CERTIFICATE-----/' '{*}'

for CERT in "$TMP_DIR"/cert-*; do
  keytool -importcert -noprompt \
    -alias "rds-$(basename "$CERT")" \
    -file "$CERT" \
    -keystore "$TRUSTSTORE" \
    -storetype PKCS12 \
    -storepass "$TS_PASS" >/dev/null
done

rm -rf "$TMP_DIR"
chmod 600 "$TRUSTSTORE"

# 3. Write only what the app needs (all SSL settings are added here, in one place)
JDBC_URL=$(echo "$SECRET" | jq -r .jdbc_url)

cat > "$ENV_FILE" <<ENV
DB_URL=${JDBC_URL}?sslMode=VERIFY_IDENTITY&trustCertificateKeyStoreUrl=file:${TRUSTSTORE}&trustCertificateKeyStoreType=PKCS12&trustCertificateKeyStorePassword=${TS_PASS}
DB_USERNAME=$(echo "$SECRET" | jq -r .username)
DB_PASSWORD=$(echo "$SECRET" | jq -r .password)
ENV

# Only root can read these files
chmod 600 "$ENV_FILE"

echo "DB credentials and RDS truststore loaded into /etc/bankapp"
