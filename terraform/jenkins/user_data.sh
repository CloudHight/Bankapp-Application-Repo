#!/usr/bin/env bash
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive
exec > >(tee -a /var/log/bankapp-jenkins-bootstrap.log) 2>&1

# Base operating system and build prerequisites.
apt-get update
apt-get upgrade -y
apt-get install -y --no-install-recommends \
  ca-certificates curl wget gnupg fontconfig \
  libfreetype6 libharfbuzz0b \
  openjdk-21-jre-headless openjdk-17-jdk-headless \
  maven git unzip jq python3 software-properties-common
add-apt-repository -y universe
apt-get update
apt-get install -y --no-install-recommends docker.io snapd
systemctl enable --now docker

# Jenkins LTS uses Java 21. JDK 17 remains installed for BankApp builds.
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
  -o /etc/apt/keyrings/jenkins-keyring.asc
chmod a+r /etc/apt/keyrings/jenkins-keyring.asc
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  > /etc/apt/sources.list.d/jenkins.list
apt-get update
apt-get install -y --no-install-recommends jenkins
usermod -aG docker jenkins

# AWS CLI v2 for the deployment stages.
curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip \
  -o /tmp/awscliv2.zip
unzip -q /tmp/awscliv2.zip -d /tmp
/tmp/aws/install
rm -rf /tmp/awscliv2.zip /tmp/aws

# Trivy from its official apt repository for image and secret scans.
curl -fsSL https://aquasecurity.github.io/trivy-repo/deb/public.key \
  | gpg --dearmor -o /usr/share/keyrings/trivy.gpg
echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" \
  > /etc/apt/sources.list.d/trivy.list
apt-get update
apt-get install -y --no-install-recommends trivy

# BankApp builds use JDK 17. Jenkins itself is launched with Java 21 by its service unit.
update-alternatives --set java /usr/lib/jvm/java-17-openjdk-amd64/bin/java

cat > /etc/profile.d/bankapp-jdk.sh <<'EOF'
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
EOF

# No inbound security-group access: expose the UI only through SSM port forwarding.
cat > /etc/default/jenkins <<'EOF'
JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
JENKINS_LISTEN_ADDRESS=127.0.0.1
EOF

mkdir -p /etc/systemd/system/jenkins.service.d
cat > /etc/systemd/system/jenkins.service.d/override.conf <<'EOF'
[Service]
Environment="JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64"
Environment="JENKINS_LISTEN_ADDRESS=127.0.0.1"
Environment="CASC_JENKINS_CONFIG=/var/lib/jenkins/casc/jenkins.yaml"
EOF

mkdir -p /var/lib/jenkins/casc
echo '${jenkins_casc_b64}' | base64 -d > /var/lib/jenkins/casc/jenkins.yaml
chown -R jenkins:jenkins /var/lib/jenkins/casc

# Small swap cushion for Maven, Docker, and scanning on the lean instance.
if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# Ubuntu's SSM agent normally ships preinstalled; ensure it is running.
if ! snap list amazon-ssm-agent >/dev/null 2>&1; then
  snap install amazon-ssm-agent --classic
fi
systemctl enable --now snap.amazon-ssm-agent.amazon-ssm-agent.service

systemctl daemon-reload
systemctl enable jenkins
systemctl restart jenkins

# Do not print the setup password; it remains readable only on the instance.
for _ in $(seq 1 30); do
  if curl -fsS http://127.0.0.1:8080/login >/dev/null; then
    echo "Jenkins bootstrap completed at $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    exit 0
  fi
  sleep 5
done

echo "Jenkins did not become ready in time" >&2
exit 1
