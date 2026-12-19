#!/bin/bash
set -e

# Counterpart of macos/setup/brew/bitwarden.sh (the desktop app cask).
# winget id verified 2026-12-20.
winget install --source winget --id "Bitwarden.Bitwarden" -e --accept-package-agreements --accept-source-agreements