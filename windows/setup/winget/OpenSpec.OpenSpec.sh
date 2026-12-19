#!/bin/bash
set -e

# OpenSpec CLI: structured change proposals and specification management.
# Counterpart of macos/setup/brew/openspec.sh. The macOS formula is a
# homebrew-core package; on Windows it is available through winget.
winget install --source winget --id "OpenSpec.OpenSpec" -e --accept-package-agreements --accept-source-agreements