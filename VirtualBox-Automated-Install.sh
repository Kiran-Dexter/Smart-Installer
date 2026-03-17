#!/bin/bash

# ============================================
# Smart VirtualBox Installer (Auto OS Detect)
# ============================================

set -o errexit
set -o pipefail
set -o nounset

LOG_FILE="/tmp/vbox_install_$(date +%d%m%Y_%H%M).log"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "$1" | tee -a "$LOG_FILE"
}

error_exit() {
    log "${RED}[ERROR] $1${NC}"
    log "Check log: $LOG_FILE"
    exit 1
}

check_root() {
    [[ "$EUID" -eq 0 ]] || error_exit "Run as root"
}

check_internet() {
    log "${YELLOW}Checking internet...${NC}"
    ping -c 2 8.8.8.8 &>/dev/null || error_exit "No internet"
}

detect_os() {
    log "${YELLOW}Detecting OS...${NC}"

    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS_ID=$ID
        OS_CODENAME=${VERSION_CODENAME:-}
    else
        error_exit "Cannot detect OS"
    fi

    log "Detected: $OS_ID ($OS_CODENAME)"

    if [[ "$OS_ID" != "ubuntu" && "$OS_ID" != "debian" ]]; then
        error_exit "Unsupported OS: $OS_ID"
    fi

    # Fallback if codename missing
    if [[ -z "$OS_CODENAME" ]]; then
        OS_CODENAME=$(lsb_release -cs || true)
    fi

    [[ -n "$OS_CODENAME" ]] || error_exit "Could not determine codename"
}

validate_repo() {
    log "${YELLOW}Validating Oracle repo for $OS_CODENAME...${NC}"

    if wget --spider -q "https://download.virtualbox.org/virtualbox/debian/dists/$OS_CODENAME/Release"; then
        log "${GREEN}[OK] Repo exists for $OS_CODENAME${NC}"
    else
        log "${RED}[WARN] Repo not found for $OS_CODENAME${NC}"
        log "${YELLOW}Falling back to 'jammy' (most compatible)${NC}"
        OS_CODENAME="jammy"
    fi
}

fix_dpkg() {
    log "${YELLOW}Fixing dpkg...${NC}"
    dpkg --configure -a >> "$LOG_FILE" 2>&1 || true
    apt --fix-broken install -y >> "$LOG_FILE" 2>&1 || error_exit "dpkg fix failed"
}

cleanup() {
    log "${YELLOW}Cleaning old VirtualBox...${NC}"

    apt purge -y virtualbox* dkms >> "$LOG_FILE" 2>&1 || true
    rm -rf /var/lib/dkms/virtualbox* || true
    rm -f /var/crash/virtualbox* || true

    apt autoremove -y >> "$LOG_FILE" 2>&1
}

install_deps() {
    log "${YELLOW}Installing dependencies...${NC}"

    apt update >> "$LOG_FILE" 2>&1

    apt install -y build-essential dkms wget gnupg2 curl \
        linux-headers-$(uname -r) >> "$LOG_FILE" 2>&1 \
        || error_exit "Dependency install failed"
}

add_repo() {
    log "${YELLOW}Adding Oracle repo...${NC}"

    mkdir -p /etc/apt/keyrings

    curl -fsSL https://www.virtualbox.org/download/oracle_vbox_2016.asc \
        | gpg --dearmor -o /etc/apt/keyrings/oracle_vbox.gpg \
        || error_exit "GPG key failed"

    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/oracle_vbox.gpg] \
https://download.virtualbox.org/virtualbox/debian $OS_CODENAME contrib" \
        > /etc/apt/sources.list.d/virtualbox.list

    apt update >> "$LOG_FILE" 2>&1 || error_exit "Repo update failed"
}

get_latest_vbox_pkg() {
    log "${YELLOW}Detecting latest VirtualBox package...${NC}"

    PKG=$(apt-cache search '^virtualbox-[0-9]+\.[0-9]+$' | sort -V | tail -n1 | awk '{print $1}')

    if [[ -z "$PKG" ]]; then
        error_exit "Could not find VirtualBox package"
    fi

    log "Latest package: $PKG"
}

install_vbox() {
    log "${YELLOW}Installing $PKG...${NC}"

    apt install -y "$PKG" >> "$LOG_FILE" 2>&1 \
        || error_exit "VirtualBox install failed"
}

load_modules() {
    log "${YELLOW}Loading kernel modules...${NC}"

    if ! modprobe vboxdrv 2>/dev/null; then
        error_exit "vboxdrv failed — likely Secure Boot or DKMS issue"
    fi
}

add_user() {
    USER_NAME=${SUDO_USER:-$USER}
    usermod -aG vboxusers "$USER_NAME"
    log "${GREEN}User added to vboxusers${NC}"
}

secure_boot_warn() {
    if command -v mokutil &>/dev/null; then
        if mokutil --sb-state | grep -q enabled; then
            log "${RED}[WARNING] Secure Boot ENABLED${NC}"
        fi
    fi
}

main() {
    log "${GREEN}=== Smart VirtualBox Installer ===${NC}"

    check_root
    check_internet
    detect_os
    validate_repo
    fix_dpkg
    cleanup
    install_deps
    add_repo
    get_latest_vbox_pkg
    install_vbox
    load_modules
    add_user
    secure_boot_warn

    log "${GREEN}==================================${NC}"
    log "${GREEN}DONE. Reboot recommended.${NC}"
    log "Log: $LOG_FILE"
}

main
