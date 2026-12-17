#!/bin/bash
set -e

IFS=. read -r macos_major macos_minor _ <<< "$(sw_vers -productVersion)"
if [[ "$(uname -m)" != arm64 ]] || (( macos_major < 27 || (macos_major == 27 && macos_minor < 3) )); then
    echo "NoLive requires Apple silicon and macOS 27.3 or newer."
    exit 77  # Report an unsupported platform to the Homebrew runner.
fi

brew tap syscl/tap
brew trust --cask syscl/tap/nolive

brew install --cask syscl/tap/nolive
