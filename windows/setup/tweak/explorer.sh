#!/bin/bash
set -e

# Windows File Explorer tweaks: show hidden files, show file extensions,
# show full path in title bar. Counterpart of macos/setup/tweak/finder.sh.

# Show hidden files, super-hidden files, and protected OS files
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v Hidden /t REG_DWORD /d 1 /f >/dev/null 2>&1 || true
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v ShowSuperHidden /t REG_DWORD /d 1 /f >/dev/null 2>&1 || true

# Show file name extensions
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v HideFileExt /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true

# Show full path in title bar
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState" \
    /v FullPath /t REG_DWORD /d 1 /f >/dev/null 2>&1 || true

# Show expand to current folder in navigation pane
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v NavPaneExpandToCurrentFolder /t REG_DWORD /d 1 /f >/dev/null 2>&1 || true

# Launch Explorer with This PC, not Quick Access
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v LaunchTo /t REG_DWORD /d 1 /f >/dev/null 2>&1 || true

# Restart Explorer to apply changes (non-fatal if it fails)
taskkill /f /im explorer.exe >/dev/null 2>&1 || true
start explorer.exe >/dev/null 2>&1 || true

echo "✅ explorer: set to show hidden files, extensions, and full paths."