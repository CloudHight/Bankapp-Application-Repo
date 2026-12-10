#!/usr/bin/env bash
set -euo pipefail

AWS_REGION="${aws_region}"
DB_SECRET_ID="${db_secret_id}"
SONARQUBE_IMAGE="sonarqube:lts-community"
POSTGRES_IMAGE="postgres:16-alpine"
DATA_DIR="/opt/sonarqube"

log() {
  echo "[$(date -u '+%Y-%m-%dT%H:%M:%SZ')] $*"
}

log "Updating system packages and installing prerequisites..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y --no-install-recommends   ca-certificates   curl   gnupg   jq   unzip

if ! command -v aws >/dev/null 2>&1; then
  log "Installing AWS CLI v2..."
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
  unzip -q "/tmp/awscliv2.zip" -d "/tmp"
  /tmp/aws/install --update
  rm -rf "/tmp/awscliv2.zip" "/tmp/aws"
fi

log "Configuring kernel parameters for SonarQube..."
sysctl -w vm.max_map_count=524288
sysctl -w fs.file-max=131072
cat >/etc/sysctl.d/99-sonarqube.conf <<'EOF'
vm.max_map_count=524288
fs.file-max=131072
EOF
sysctl --system >/dev/null

log "Installing Docker Engine and Compose plugin..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL "https://download.docker.com/linux/ubuntu/gpg" | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

echo   "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu   $(. /etc/os-release && echo "$VERSION_CODENAME") stable"   >/etc/apt/sources.list.d/docker.list

apt-get update -y
apt-get install -y --no-install-recommends   docker-ce   docker-ce-cli   containerd.io   docker-buildx-plugin   docker-compose-plugin

systemctl enable --now docker

log "Fetching database password from AWS Secrets Manager ($${DB_SECRET_ID})..."
DB_PASSWORD=""
for attempt in $(seq 1 10); do
  if DB_PASSWORD="$(aws secretsmanager get-secret-value       --region "$AWS_REGION"       --secret-id "$DB_SECRET_ID"       --query 'SecretString'       --output text 2>/dev/null)" && [ -n "$DB_PASSWORD" ]; then
    break
  fi
  log "Waiting for Secrets Manager secret $${DB_SECRET_ID} (attempt $${attempt}/10)..."
  sleep 5
done

if [ -z "$DB_PASSWORD" ]; then
  log "ERROR: Failed to retrieve $${DB_SECRET_ID} from Secrets Manager."
  exit 1
fi

log "Creating SonarQube directories and Compose configuration..."
mkdir -p   "$${DATA_DIR}/pgdata"   "$${DATA_DIR}/sonarqube_data"   "$${DATA_DIR}/sonarqube_extensions"   "$${DATA_DIR}/sonarqube_logs"

chown -R 1000:1000   "$${DATA_DIR}/sonarqube_data"   "$${DATA_DIR}/sonarqube_extensions"   "$${DATA_DIR}/sonarqube_logs"

cat >"$${DATA_DIR}/.env" <<EOF
POSTGRES_DB=sonarqube
POSTGRES_USER=sonar
POSTGRES_PASSWORD=$${DB_PASSWORD}
SONARQUBE_IMAGE=$${SONARQUBE_IMAGE}
POSTGRES_IMAGE=$${POSTGRES_IMAGE}
EOF
chmod 600 "$${DATA_DIR}/.env"

cat >"$${DATA_DIR}/docker-compose.yml" <<'EOF'
services:
  db:
    image: $${POSTGRES_IMAGE}
    container_name: sonarqube-db
    restart: unless-stopped
    environment:
      POSTGRES_DB: $${POSTGRES_DB}
      POSTGRES_USER: $${POSTGRES_USER}
      POSTGRES_PASSWORD: $${POSTGRES_PASSWORD}
    volumes:
      - /opt/sonarqube/pgdata:/var/lib/postgresql/data
    networks:
      - sonarnet
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 10s
      timeout: 5s
      retries: 5

  sonarqube:
    image: $${SONARQUBE_IMAGE}
    container_name: sonarqube
    restart: unless-stopped
    depends_on:
      db:
        condition: service_healthy
    ports:
      - "9000:9000"
    environment:
      SONAR_JDBC_URL: jdbc:postgresql://db:5432/$${POSTGRES_DB}
      SONAR_JDBC_USERNAME: $${POSTGRES_USER}
      SONAR_JDBC_PASSWORD: $${POSTGRES_PASSWORD}
    volumes:
      - /opt/sonarqube/sonarqube_data:/opt/sonarqube/data
      - /opt/sonarqube/sonarqube_extensions:/opt/sonarqube/extensions
      - /opt/sonarqube/sonarqube_logs:/opt/sonarqube/logs
    networks:
      - sonarnet
    ulimits:
      nofile:
        soft: 65536
        hard: 65536
      nproc:
        soft: 4096
        hard: 4096

networks:
  sonarnet:
    driver: bridge
EOF

log "Starting PostgreSQL and SonarQube containers..."
cd "$DATA_DIR"
docker compose pull
docker compose up -d

log "Bootstrap complete."
