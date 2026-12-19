#!/bin/bash
set -e

# whkd (Windows Hotkey Daemon): a lightweight key remapper for Windows.
# Counterpart of macos keyd/keyd-application-mapper for Alacritty's Ctrl+C fix.
# whkd is the recommended companion to komorebi (tiling WM) but can be used
# standalone for simple key remapping. It reads a whkdrc config file.
#
# If komorebi is also desired, install it separately:
#   winget install "JesseDuffield.lazygit"  # not related; komorebi is:
#   winget install "komorebi.komorebi"
winget install --source winget --id "LGUG2Z.whkd" -e --accept-package-agreements --accept-source-agreements