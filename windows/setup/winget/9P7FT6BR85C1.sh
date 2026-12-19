#!/bin/bash
set -e

# Bitwarden CLI (bw.exe) from the Microsoft Store. The store id is the winget id
# for Store-sourced packages. Counterpart of macos/setup/brew/bitwarden-cli.sh.
# The `--source msstore` is required for Store-sourced packages.
winget install --id "9P7FT6BR85C1" -e --source msstore --accept-package-agreements --accept-source-agreements