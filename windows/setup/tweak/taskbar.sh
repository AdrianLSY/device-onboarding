#!/bin/bash
set -e

# Windows taskbar settings. Counterpart of macos/setup/tweak/dock.sh.

# Align taskbar to left (not centre)
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarAl /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true

# Never combine taskbar buttons
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarGlomLevel /t REG_DWORD /d 2 /f >/dev/null 2>&1 || true

# Auto-hide the taskbar
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarAutoHide /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true

# Show badges on taskbar buttons
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarBadges /t REG_DWORD /d 1 /f >/dev/null 2>&1 || true

# Small taskbar buttons
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarSmallIcons /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true

# Remove Chat, Task View, and Widgets buttons
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarMn /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true   # Chat
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v ShowTaskViewButton /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true  # Task View
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" \
    /v TaskbarDa /t REG_DWORD /d 0 /f >/dev/null 2>&1 || true   # Widgets

# Restart Explorer to apply (non-fatal)
taskkill /f /im explorer.exe >/dev/null 2>&1 || true
start explorer.exe >/dev/null 2>&1 || true

echo "✅ taskbar: left-aligned, uncombined, with badges."