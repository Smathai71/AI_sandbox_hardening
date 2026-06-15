#!/bin/bash

################################################################################
# AI Sandbox Hardening - Automated Deployment Script
# 
# This script automates the installation and configuration of a hardened
# sandbox environment for untrusted AI agents on Linux systems.
#
# Usage: sudo bash deploy-sandbox.sh
################################################################################

set -e  # Exit on error

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

################################################################################
# Prerequisite Checks
################################################################################

log_info "Starting AI Sandbox Hardening Deployment..."

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    log_error "This script must be run as root (use: sudo bash deploy-sandbox.sh)"
    exit 1
fi

# Check for required commands
for cmd in auditctl auditd systemctl sysctl; do
    if ! command -v $cmd &> /dev/null; then
        log_warning "Command '$cmd' not found. Installing dependencies..."
        apt-get update && apt-get install -y auditd audispd-plugins
        break
    fi
done

log_success "Prerequisites verified"

################################################################################
# Create Sandbox User and Group
################################################################################

log_info "Creating sandbox user and group..."

# Check if group exists
if ! getent group ai-sandbox-group > /dev/null; then
    groupadd -r ai-sandbox-group
    log_success "Created group: ai-sandbox-group"
else
    log_warning "Group 'ai-sandbox-group' already exists"
fi

# Check if user exists
if ! getent passwd ai-sandbox-user > /dev/null; then
    useradd -r \
        -d /var/lib/ai-sandbox \
        -s /bin/false \
        -g ai-sandbox-group \
        ai-sandbox-user
    log_success "Created user: ai-sandbox-user"
else
    log_warning "User 'ai-sandbox-user' already exists"
fi

################################################################################
# Create Sandbox Directories
################################################################################

log_info "Creating sandbox directory structure..."

mkdir -p /var/lib/ai-sandbox/workspace
mkdir -p /var/log/ai-sandbox

chown -R ai-sandbox-user:ai-sandbox-group /var/lib/ai-sandbox
chmod 750 /var/lib/ai-sandbox
chmod 755 /var/lib/ai-sandbox/workspace

chown ai-sandbox-user:ai-sandbox-group /var/log/ai-sandbox
chmod 750 /var/log/ai-sandbox

log_success "Sandbox directories created at /var/lib/ai-sandbox"

################################################################################
# Deploy auditd Configuration
################################################################################

log_info "Deploying auditd rules..."

if [ -f "configs/audit.rules" ]; then
    cp configs/audit.rules /etc/audit/rules.d/ai-sandbox.rules
    chmod 640 /etc/audit/rules.d/ai-sandbox.rules
    
    # Load audit rules
    auditctl -R /etc/audit/rules.d/ai-sandbox.rules
    
    # Restart auditd service
    systemctl restart auditd
    
    log_success "Auditd rules deployed and loaded"
else
    log_error "Could not find configs/audit.rules"
    exit 1
fi

################################################################################
# Deploy systemd Service
################################################################################

log_info "Deploying systemd service configuration..."

if [ -f "configs/ai-agent-sandbox.service" ]; then
    cp configs/ai-agent-sandbox.service /etc/systemd/system/
    chmod 644 /etc/systemd/system/ai-agent-sandbox.service
    
    # Reload systemd daemon
    systemctl daemon-reload
    
    # Enable service to start on boot
    systemctl enable ai-agent-sandbox.service
    
    log_success "Systemd service deployed and enabled"
else
    log_error "Could not find configs/ai-agent-sandbox.service"
    exit 1
fi

################################################################################
# Apply Kernel Hardening
################################################################################

log_info "Applying kernel hardening parameters..."

if [ -f "configs/sysctl-hardening.conf" ]; then
    # Create persistent sysctl configuration
    cp configs/sysctl-hardening.conf /etc/sysctl.d/99-ai-sandbox-hardening.conf
    chmod 644 /etc/sysctl.d/99-ai-sandbox-hardening.conf
    
    # Apply the settings
    sysctl -p /etc/sysctl.d/99-ai-sandbox-hardening.conf > /dev/null
    
    log_success "Kernel hardening parameters applied"
else
    log_error "Could not find configs/sysctl-hardening.conf"
    exit 1
fi

################################################################################
# Verification & Status
################################################################################

log_info "Verifying deployment..."

# Check auditd status
if systemctl is-active --quiet auditd; then
    log_success "auditd service is running"
else
    log_warning "auditd service is not running"
fi

# Check systemd service is enabled
if systemctl is-enabled --quiet ai-agent-sandbox.service; then
    log_success "ai-agent-sandbox service is enabled"
else
    log_warning "ai-agent-sandbox service is not enabled"
fi

# Display audit rules
log_info "Current audit rules for AI sandbox:"
auditctl -l | grep ai_ || log_warning "No ai_ rules found"

################################################################################
# Post-Deployment Instructions
################################################################################

log_success "================================"
log_success "AI Sandbox Hardening Deployed!"
log_success "================================"

echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "1. Review the systemd service: systemctl cat ai-agent-sandbox.service"
echo "2. Check audit rules: auditctl -l | grep ai_"
echo "3. View kernel hardening: sysctl -n kernel.randomize_va_space"
echo ""
echo -e "${BLUE}Starting the Sandbox Service:${NC}"
echo "  sudo systemctl start ai-agent-sandbox.service"
echo ""
echo -e "${BLUE}Monitoring Audit Logs:${NC}"
echo "  sudo ausearch -k ai_runtime_exec"
echo "  sudo ausearch -k ai_network_socket"
echo "  sudo ausearch -k priv_escalation"
echo ""
echo -e "${BLUE}Security Analysis:${NC}"
echo "  sudo systemd-analyze security ai-agent-sandbox.service"
echo ""
echo -e "${YELLOW}Important:${NC}"
echo "  - Ensure your AI agent runtime is installed at: /var/lib/ai-sandbox/agent_runtime.py"
echo "  - Workspace directory: /var/lib/ai-sandbox/workspace"
echo "  - Logs directory: /var/log/ai-sandbox"
echo "  - Configuration files: /etc/audit/rules.d/ai-sandbox.rules"
echo ""

log_success "Deployment complete!"
exit 0