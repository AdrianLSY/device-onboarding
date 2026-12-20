#!/bin/bash
set -e

# Seat-scoped access to hidraw devices: uaccess makes systemd-logind grant an
# ACL to the ACTIVE seat user, instead of the old MODE="0666" world-writable
# nodes that let any local process sniff or inject HID traffic (keyboards
# included). Tag the device before systemd's 73-seat-late.rules applies the ACL.
UDEV_RULE_FILE="/etc/udev/rules.d/70-hidraw-permissions.rules"
OLD_RULE_FILE="/etc/udev/rules.d/99-hidraw-permissions.rules"

sudo tee "$UDEV_RULE_FILE" > /dev/null << 'EOF'
KERNEL=="hidraw*", SUBSYSTEM=="hidraw", TAG+="uaccess"
EOF

# Retire the old filename, including the version that granted MODE="0666".
if [[ -e "$OLD_RULE_FILE" || -L "$OLD_RULE_FILE" ]]; then
    sudo mv --backup=numbered -- "$OLD_RULE_FILE" "$OLD_RULE_FILE.bak"
fi

# Reload rules and re-trigger so logind applies ACLs to already-present nodes
# (replaces the old blanket `chmod a+rw /dev/hidraw*`).
sudo udevadm control --reload-rules
sudo udevadm trigger --settle --subsystem-match=hidraw
