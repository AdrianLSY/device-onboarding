#!/bin/bash
set -e

# Windows Terminal: the modern, GPU-accelerated terminal emulator from Microsoft.
# Counterpart of macos/setup/brew/ghostty.sh (both are the platform's modern
# GPU-accelerated terminal; Ghostty is macOS-native, Terminal is Windows-native).
# Ships with profiles for PowerShell, Cmd, WSL, and SSH.
winget install --source winget --id "Microsoft.WindowsTerminal" -e --accept-package-agreements --accept-source-agreements