#!/bin/bash
set -euo pipefail

exec > >(tee -a /var/log/nexus-setup.log) 2>&1

sudo rpm --import https://yum.corretto.aws/corretto.key
sudo curl -L -o /etc/yum.repos.d/corretto.repo https://yum.corretto.aws/corretto.repo

# Install required packages
yum install -y java-17-amazon-corretto-devel wget curl unzip

# Install AWS CLI v2
cd /tmp

curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" \
  -o awscliv2.zip

unzip -q awscliv2.zip

./aws/install --update

# Verify installation
/usr/local/bin/aws --version

rm -rf /tmp/aws /tmp/awscliv2.zip
sudo yum install -y curl unzip

mkdir -p /opt/nexus/
mkdir -p /tmp/nexus/
cd /tmp/nexus/
NEXUSURL="https://download.sonatype.com/nexus/3/nexus-unix-x86-64-3.78.0-14.tar.gz"
wget $NEXUSURL -O nexus.tar.gz
sleep 10
EXTOUT=`tar xzvf nexus.tar.gz`
NEXUSDIR=`echo $EXTOUT | cut -d '/' -f1`
sleep 5
rm -rf /tmp/nexus/nexus.tar.gz
cp -r /tmp/nexus/* /opt/nexus/
sleep 5
id nexus &>/dev/null || useradd nexus
chown -R nexus.nexus /opt/nexus
cat <<EOT>> /etc/systemd/system/nexus.service
[Unit]
Description=nexus service
After=network.target

[Service]
Type=forking
LimitNOFILE=65536
ExecStart=/opt/nexus/$NEXUSDIR/bin/nexus start
ExecStop=/opt/nexus/$NEXUSDIR/bin/nexus stop
User=nexus
Restart=on-abort

[Install]
WantedBy=multi-user.target

EOT

echo 'run_as_user="nexus"' > /opt/nexus/$NEXUSDIR/bin/nexus.rc
systemctl daemon-reload
systemctl start nexus
systemctl enable nexus
echo "Waiting for Nexus to start..."

until curl -s -o /dev/null \
  -w "%{http_code}" \
  http://localhost:8081/service/rest/v1/status \
  | grep -q "^200$"; do

    echo "Nexus is not ready yet..."
    sleep 10

done

echo "Nexus is ready!"

# AWS configuration
export AWS_DEFAULT_REGION="eu-west-3"

echo "Retrieving Nexus passwords from Secrets Manager..."

ADMIN_PASSWORD=$(/usr/local/bin/aws secretsmanager get-secret-value \
  --secret-id nexus/admin \
  --query SecretString \
  --output text)

JENKINS_PASSWORD=$(/usr/local/bin/aws secretsmanager get-secret-value \
  --secret-id nexus/jenkins \
  --query SecretString \
  --output text)

DOCKER_PASSWORD=$(/usr/local/bin/aws secretsmanager get-secret-value \
  --secret-id nexus/docker-pull \
  --query SecretString \
  --output text)

# Validate retrieval without printing passwords
test -n "$ADMIN_PASSWORD"
test -n "$JENKINS_PASSWORD"
test -n "$DOCKER_PASSWORD"

echo "All Nexus passwords retrieved successfully."