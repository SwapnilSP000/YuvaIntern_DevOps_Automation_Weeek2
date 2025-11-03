#!/bin/bash
# setup_environment.sh
# Purpose: Install Docker, kubectl, and Minikube. Produce setup_log.txt with output.
# Usage: sudo bash setup_environment.sh
set -o errexit
set -o pipefail
set -o nounset

LOGFILE="setup_log.txt"
echo "==== Setup started: $(date) ====" | tee -a "$LOGFILE"

# Helper to run commands and log
run() {
  echo ">>> $*" | tee -a "$LOGFILE"
  if ! "$@" >>"$LOGFILE" 2>&1; then
    echo "ERROR: command failed: $*" | tee -a "$LOGFILE"
    exit 1
  fi
}

# Update system
run apt update -y
run apt upgrade -y

# Install basic tools
run apt install -y curl wget apt-transport-https ca-certificates gnupg lsb-release software-properties-common

# Install Docker (if not present)
if ! command -v docker >/dev/null 2>&1; then
  echo "Installing Docker..." | tee -a "$LOGFILE"
  run curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
    $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
  run apt update -y
  run apt install -y docker-ce docker-ce-cli containerd.io
  run systemctl enable docker
  run systemctl start docker
else
  echo "Docker already installed." | tee -a "$LOGFILE"
fi

# Add current user to docker group (non-root use)
if ! groups "$SUDO_USER" 2>/dev/null | grep -q docker; then
  echo "Adding $SUDO_USER to docker group (you may need to logout/login)" | tee -a "$LOGFILE"
  run usermod -aG docker "$SUDO_USER"
fi

# Install kubectl (if not present)
if ! command -v kubectl >/dev/null 2>&1; then
  echo "Installing kubectl..." | tee -a "$LOGFILE"
  run curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
  run install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
  rm -f kubectl
else
  echo "kubectl already installed." | tee -a "$LOGFILE"
fi

# Install Minikube (if not present)
if ! command -v minikube >/dev/null 2>&1; then
  echo "Installing Minikube..." | tee -a "$LOGFILE"
  run curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
  run install minikube-linux-amd64 /usr/local/bin/minikube
  rm -f minikube-linux-amd64
else
  echo "Minikube already installed." | tee -a "$LOGFILE"
fi

echo "Setup finished: $(date)" | tee -a "$LOGFILE"
echo "Log saved to $LOGFILE"
