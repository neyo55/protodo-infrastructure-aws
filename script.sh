#!/bin/bash

# script.sh - EC2 Bootstrap Script for ProTodo Production Environment

# ==========================================================
# PRODUCTION EC2 BASE INSTALL SCRIPT
# Ubuntu 22.04 (Jammy)
# Idempotent & Safe to Re-run
# Installs:
#   - Python toolchain
#   - Nginx
#   - Docker CE (official)
#   - Docker Compose v2 plugin
#   - PostgreSQL client
#   - AWS CloudWatch Agent (RAM/Disk Monitoring)
#   - UFW firewall
# ==========================================================

# Exit immediately if a command exits with a non-zero status,
# if an undefined variable is used, or if any command in a pipeline fails
set -euo pipefail

# Redirect all output (stdout and stderr) to a log file while still printing to console
LOG_FILE="/var/log/ec2-bootstrap.log"
exec > >(tee -a ${LOG_FILE}) 2>&1

echo "=========================================================="
echo "STARTED: ProTodo Bootstrap at $(date)"
echo "=========================================================="

# Set non-interactive mode for apt-get to avoid prompts
export DEBIAN_FRONTEND=noninteractive

# ----------------------------------------------------------
# 1. SYSTEM UPDATE
# ----------------------------------------------------------
echo ">>> [1/8] Updating system..."

apt-get update -y
apt-get upgrade -y

# ----------------------------------------------------------
# 2. BASE DEPENDENCIES
# ----------------------------------------------------------
echo ">>> [2/8] Installing base dependencies..."

apt-get install -y \
  curl \
  wget \
  unzip \
  ca-certificates \
  gnupg \
  lsb-release \
  software-properties-common \
  apt-transport-https \
  collectd \
  awscli

# ----------------------------------------------------------
# 3. PYTHON TOOLCHAIN
# ----------------------------------------------------------
echo ">>> [3/8] Installing Python environment..."

apt-get install -y \
  python3-pip \
  python3-venv \
  python3-dev \
  build-essential

# ----------------------------------------------------------
# 4. NGINX
# ----------------------------------------------------------
echo ">>> [4/8] Installing Nginx..."

apt-get install -y nginx

systemctl enable nginx
systemctl restart nginx

if ! systemctl is-active --quiet nginx; then
  echo "❌ Nginx failed to start"
  exit 1
fi

echo "    ✔ Nginx running"

# ----------------------------------------------------------
# 5. CLEAN DOCKER TRANSITION (CRITICAL SECTION)
# ----------------------------------------------------------
echo ">>> [5/8] Installing Docker CE (official)..."

# Stop services if they exist
systemctl stop docker 2>/dev/null || true
systemctl stop docker.socket 2>/dev/null || true
systemctl stop containerd 2>/dev/null || true

# Remove Ubuntu docker packages if present
apt-get remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true

# Clean runtime leftovers (safe on fresh server)
rm -rf /var/lib/docker
rm -rf /var/lib/containerd
rm -rf /run/docker.sock
rm -rf /run/containerd

# Setup Docker official repo (idempotent)
install -m 0755 -d /etc/apt/keyrings

if [ ! -f /etc/apt/keyrings/docker.gpg ]; then
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
    gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
fi

# Add Docker repo if not already present
if [ ! -f /etc/apt/sources.list.d/docker.list ]; then
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu \
    $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list
fi

apt-get update -y

# Install Docker CE + Compose plugin
apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin

systemctl daemon-reload
systemctl enable docker
systemctl start docker

# Add ubuntu user to docker group (safe)
if id "ubuntu" &>/dev/null; then
  usermod -aG docker ubuntu || true
fi

# Verify Docker
if ! docker --version >/dev/null 2>&1; then
  echo "❌ Docker failed"
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "❌ Docker Compose failed"
  exit 1
fi

echo "    ✔ Docker CE installed and running"

# ----------------------------------------------------------
# 6. POSTGRES CLIENT
# ----------------------------------------------------------
echo ">>> [6/8] Installing PostgreSQL client..."

apt-get install -y postgresql-client

echo "    ✔ PostgreSQL client installed"

# ----------------------------------------------------------
# 7. CLOUDWATCH AGENT
# ----------------------------------------------------------
echo ">>> [7/8] Installing & Configuring CloudWatch Agent..."

# Download the agent
wget -q https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb

# Install package
dpkg -i -E ./amazon-cloudwatch-agent.deb

# Create Configuration File (Monitors Memory & Disk)
# UPDATED: Adds ASG Dimensions and simplifies Disk metrics
cat <<EOF > /opt/aws/amazon-cloudwatch-agent/bin/config.json
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root"
  },
  "metrics": {
    "append_dimensions": {
      "AutoScalingGroupName": "\${aws:AutoScalingGroupName}",
      "ImageId": "\${aws:ImageId}",
      "InstanceId": "\${aws:InstanceId}",
      "InstanceType": "\${aws:InstanceType}"
    },
    "aggregation_dimensions": [
      ["AutoScalingGroupName"],
      ["AutoScalingGroupName", "path"] 
    ],
    "metrics_collected": {
      "mem": {
        "measurement": [
          "mem_used_percent"
        ]
      },
      "disk": {
        "measurement": [
          "used_percent"
        ],
        "resources": [
          "/"
        ],
        "drop_device": true
      }
    }
  }
}
EOF

# # Create Configuration File (Monitors Memory & Disk)
# cat <<EOF > /opt/aws/amazon-cloudwatch-agent/bin/config.json
# {
#   "agent": {
#     "metrics_collection_interval": 60,
#     "run_as_user": "root"
#   },
#   "metrics": {
#     "metrics_collected": {
#       "mem": {
#         "measurement": [
#           "mem_used_percent"
#         ]
#       },
#       "disk": {
#         "measurement": [
#           "used_percent"
#         ],
#         "resources": [
#           "/"
#         ]
#       }
#     }
#   }
# }
# EOF

# Start the Agent with the config
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/bin/config.json \
  -s

echo "    ✔ CloudWatch Agent configured and running"

# ----------------------------------------------------------
# 8. FIREWALL (UFW)
# ----------------------------------------------------------
echo ">>> [8/8] Configuring UFW..."

apt-get install -y ufw

ufw allow OpenSSH || true
ufw allow 'Nginx Full' || true
ufw allow 8080/tcp || true
ufw allow 5000/tcp || true # App Port
ufw allow 9100/tcp || true # Node Exporter (Metrics)
ufw allow 3306/tcp || true
ufw allow 5500/tcp || true

ufw --force enable

echo "    ✔ UFW configured"

# ----------------------------------------------------------
# 9. APP DIRECTORY & SECURE SECRETS (UPDATED!)
# ----------------------------------------------------------
echo ">>> [9/10] Setting up App Directory & Secrets..."

APP_DIR="/home/ubuntu/protodo-app"
mkdir -p $APP_DIR

# Create the docker-compose.yml file AUTOMATICALLY
cat <<EOF > $APP_DIR/docker-compose.yml
services:
  web:
    image: neyo55/protodo-web:latest
    container_name: protodo-web
    ports:
      - "5000:5000"  
    restart: always
    env_file: .env
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"

  # Metrics Exporter
  node-exporter:
    image: prom/node-exporter:latest
    container_name: node-exporter
    command:
      - '--path.rootfs=/host'
    pid: host
    restart: always
    volumes:
      - '/:/host:ro,rslave'
EOF

# SECRETS INJECTION: Fetch the real .env file securely from AWS
echo ">>> Fetching production secrets from AWS SSM Parameter Store..."
if aws ssm get-parameter --name "/protodo/prod/env" --with-decryption --query "Parameter.Value" --output text --region eu-central-1 > $APP_DIR/.env; then
    echo "    ✔ Secrets successfully loaded into .env"
else
    echo "    ❌ Failed to load secrets from AWS. Creating empty fallback."
    touch $APP_DIR/.env
fi

# Fix Permissions so 'ubuntu' user owns everything
chown -R ubuntu:ubuntu $APP_DIR

# ==========================================
# NEW: ACTUALLY START THE CONTAINERS!
# ==========================================
echo ">>> Starting Docker containers..."
cd $APP_DIR
docker compose up -d
# ==========================================

echo "    ✔ App directory configured and Docker started"

# ----------------------------------------------------------
# 10. AUTOMATED MAINTENANCE (Cron Job The Production Way)
# ----------------------------------------------------------
echo ">>> [10/10] Scheduling Maintenance Daily Docker Prune..."

# Create a dedicated cron file in /etc/cron.d
# Syntax: Minute Hour Day Month Weekday User Command
cat <<EOF > /etc/cron.d/docker-prune
0 3 * * * root /usr/bin/docker system prune -af --filter "until=24h" >> /var/log/docker-prune.log 2>&1
EOF

# Set correct permissions (must be owned by root, not writable by others)
chmod 0644 /etc/cron.d/docker-prune

echo "    ✔ Maintenance scheduled for 3:00AM daily via /etc/cron.d/docker-prune"

# ----------------------------------------------------------
# FINAL STATUS
# ----------------------------------------------------------
echo ""
echo "=========================================================="
echo "BOOTSTRAP COMPLETE at $(date)"
echo "=========================================================="
echo "Python:          $(python3 --version)"
echo "Pip:             $(pip3 --version)"
echo "Docker:          $(docker --version)"
echo "Docker Compose:  $(docker compose version)"
echo "Nginx:           $(nginx -v 2>&1)"
echo "Postgres Client: $(psql --version)"
echo "CW Agent Status: $(systemctl is-active amazon-cloudwatch-agent)"
echo "=========================================================="
echo "Log file: ${LOG_FILE}"
echo "=========================================================="