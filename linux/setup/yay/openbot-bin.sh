#!/bin/bash
set -e

# OpenBot's desktop app (openbot.run). Not on Flathub or in the Arch and CachyOS repos;
# upstream ships only an AppImage for Linux. This community-maintained AUR package
# repackages that AppImage from github.com/openbot-hub/openbot releases (the PKGBUILD
# still uses the repo's old name, nightly-labs/openbot, which redirects there), pinned by
# b2sum. The license is PolyForm Noncommercial: commercial use needs a paid one.
yay -S --noconfirm aur/openbot-bin
