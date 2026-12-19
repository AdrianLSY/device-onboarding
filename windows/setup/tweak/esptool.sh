#!/bin/bash
set -e

# esptool: ESP32/ESP8266 flash tool, installed via pip.
# Counterpart of macos/setup/brew/esptool.sh. On macOS it is a Homebrew formula;
# on Windows there is no winget package, so it is installed with Python's pip.
# Idempotent: pip install --upgrade leaves a current install unchanged.

if ! command -v pip3 &>/dev/null && ! command -v pip &>/dev/null; then
    echo "⏭️  esptool: Python/pip is not on PATH yet. Skipping; will be offered"
    echo "    again on the next bootstrap (winget-installed Python needs a new shell)."
    exit 0
fi

PIP="$(command -v pip3 || command -v pip)"
"$PIP" install --upgrade esptool 2>/dev/null || {
    echo "ℹ️  esptool: pip install reported an issue; esptool may already be at the latest version."
}

if command -v esptool.py &>/dev/null || command -v esptool &>/dev/null; then
    echo "✅ esptool: installed."
else
    echo "⚠️  esptool: install may not have completed; try: pip install esptool"
fi