#!/bin/bash
set -e

# Leaves a trace when the machine freezes solid. CachyOS ships with every part
# of this off, so the freezes of November and December 2026 left none.

# 1. Journal: write to disk every 10 s instead of every 5 min, or the last
#    messages before a hard reset are lost, and keep 1 GB instead of 50 MB,
#    which held under a week.
JOURNAL_FILE=/etc/systemd/journald.conf.d/99-freeze-logging.conf
JOURNAL='[Journal]
SyncIntervalSec=10s
SystemMaxUse=1G'

# 2. Lockup detector: when a CPU stops responding, panic, which saves the kernel
#    log to the firmware, then reboot after 10 s. The machine restarting by
#    itself after a freeze is this at work.
SYSCTL_FILE=/etc/sysctl.d/99-freeze-logging.conf
SYSCTL='kernel.nmi_watchdog = 1
kernel.hardlockup_panic = 1
kernel.panic = 10'

# write_config <file> <content>: succeeds only if the file had to change
write_config() {
    [[ -f "$1" && "$(<"$1")" == "$2" ]] && return 1
    sudo mkdir -p "$(dirname "$1")"
    sudo tee "$1" >/dev/null <<<"$2"
}

if write_config "$JOURNAL_FILE" "$JOURNAL"; then
    sudo systemctl restart systemd-journald
fi
write_config "$SYSCTL_FILE" "$SYSCTL" || true

# 3. At the next boot, move what the firmware saved to /var/lib/systemd/pstore.
if ! systemctl is-enabled --quiet systemd-pstore.service; then
    sudo systemctl enable systemd-pstore.service
fi

# 4. Kernel command line: `nowatchdog` turns the lockup detector off, and saving
#    to the firmware is off unless asked for. Neither can change after boot.
BOOT_FILE=/etc/sdboot-manage.conf
if [[ ! -f "$BOOT_FILE" ]]; then
    echo "freeze-logging: $BOOT_FILE not found, leaving the kernel command line alone"
    exit 0
fi

OLD="$(sed -nE 's/^LINUX_OPTIONS="([^"]*)"[[:space:]]*$/\1/p' "$BOOT_FILE")"
if [[ -z "$OLD" || "$OLD" == *$'\n'* ]]; then
    echo "freeze-logging: expected one LINUX_OPTIONS=\"...\" line in $BOOT_FILE" >&2
    exit 1
fi

NEW=""
for option in $OLD; do
    case "$option" in
        nowatchdog | efi_pstore.pstore_disable=*) ;;
        *) NEW+="$option " ;;
    esac
done
NEW+="efi_pstore.pstore_disable=0"

if [[ "$NEW" != "$OLD" ]]; then
    sudo cp -p "$BOOT_FILE" "$BOOT_FILE.bak.$(date +%Y%m%d%H%M%S)"
    # Options can hold / and &, so replace the line whole instead of with s///.
    awk -v line="LINUX_OPTIONS=\"$NEW\"" '/^LINUX_OPTIONS=/ { print line; next } { print }' \
        "$BOOT_FILE" | sudo tee "$BOOT_FILE.new" >/dev/null
    sudo chmod --reference="$BOOT_FILE" "$BOOT_FILE.new"
    sudo mv "$BOOT_FILE.new" "$BOOT_FILE"
    sudo sdboot-manage gen
    echo "freeze-logging: on from the next boot"
fi
