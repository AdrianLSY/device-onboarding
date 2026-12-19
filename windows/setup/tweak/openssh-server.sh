#!/bin/bash
set -e

# Windows OpenSSH Server: enable and configure sshd for key-only remote access.
# Counterpart of macos/setup/tweak/sshd.sh.
#
# Windows ships OpenSSH Server as an optional feature (or through winget).
# The winget phase installs it; this tweak enables the service, configures it
# for key-only login, and adds the personal public key.

AUTHORIZED_KEY='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPMlo8TW3RmsPRugzbbcXMb20eoil81KFmXiRshXAdjM sites.ad.p3@gmail.com'
SSHD_CONFIG="$PROGRAMDATA/ssh/sshd_config"
AUTHORIZED_KEYS="$HOME/.ssh/authorized_keys"

# shellcheck source=lib/link.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/lib/link.sh"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

# Add the authorized key
if ! grep -qF "$(cut -d' ' -f2 <<<"$AUTHORIZED_KEY")" "$AUTHORIZED_KEYS" 2>/dev/null; then
    if [ -s "$AUTHORIZED_KEYS" ] && [ -n "$(tail -c1 "$AUTHORIZED_KEYS")" ]; then
        echo >> "$AUTHORIZED_KEYS"
    fi
    (umask 077 && printf '%s\n' "$AUTHORIZED_KEY" >> "$AUTHORIZED_KEYS")
    echo "sshd: added the sites_ad_p3 key to $AUTHORIZED_KEYS"
fi
chmod 600 "$AUTHORIZED_KEYS"

# Configure sshd for key-only authentication
SSHD_CONFIG_NEEDS_UPDATE=false
if [ -f "$SSHD_CONFIG" ]; then
    # Disable password auth
    if grep -q "^PasswordAuthentication" "$SSHD_CONFIG"; then
        sed -i 's/^PasswordAuthentication.*/PasswordAuthentication no/' "$SSHD_CONFIG"
    else
        echo "PasswordAuthentication no" >> "$SSHD_CONFIG"
    fi
    SSHD_CONFIG_NEEDS_UPDATE=true
fi

if [ "$SSHD_CONFIG_NEEDS_UPDATE" = true ]; then
    # Ensure the sshd service is set to auto-start
    powershell.exe -NoProfile -NonInteractive -Command \
        'Set-Service sshd -StartupType Automatic' >/dev/null 2>&1 || true
    powershell.exe -NoProfile -NonInteractive -Command \
        'Start-Service sshd' >/dev/null 2>&1 || true
    echo "sshd: OpenSSH Server configured for key-only login."
fi

# Check if sshd is running
if powershell.exe -NoProfile -NonInteractive -Command \
    'Get-Service sshd | ? Status -eq Running' >/dev/null 2>&1; then
    echo "🟢 sshd: OpenSSH Server is running."
else
    echo "⚠️  sshd: OpenSSH Server is not running. Enable it with:"
    echo "    PowerShell as Admin: Start-Service sshd; Set-Service sshd -StartupType Automatic"
fi