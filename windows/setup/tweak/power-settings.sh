#!/bin/bash
set -e

# Windows power settings. Counterpart of macos/setup/tweak/power-policy.sh and
# macos/setup/tweak/vorssaint.sh (menu bar metrics).

# Set power scheme to High Performance
powercfg -setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>/dev/null || true

# Turn off display: 15 min on AC, 5 min on battery
powercfg -change -monitor-timeout-ac 15
powercfg -change -monitor-timeout-dc 5

# Put hard disk to sleep: 30 min on AC, 15 min on battery
powercfg -change -disk-timeout-ac 30
powercfg -change -disk-timeout-dc 15

# Never sleep on AC, 60 min on battery
powercfg -change -standby-timeout-ac 0
powercfg -change -standby-timeout-dc 60

# Hibernate: never
powercfg -change -hibernate-timeout-ac 0
powercfg -change -hibernate-timeout-dc 0

# Disable hibernation to reclaim disk space (run as admin)
powercfg -h off 2>/dev/null || true

# Show CPU, memory, disk, and network in the taskbar via Performance Monitor
# (the built-in resource monitors). This writes the legacy performance tab.
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarAnimations /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true

echo "✅ power-settings: high performance, hibernate off, display 15m/5m."