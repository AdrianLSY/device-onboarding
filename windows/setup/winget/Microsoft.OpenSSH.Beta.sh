#!/bin/bash
set -e

# OpenSSH Server and Client for Windows. The client ships with Windows 10 1809+,
# but the server is an optional feature. This package ensures the latest version
# is available. The openssh-server.sh tweak enables and configures it.
# Counterpart of macos/setup/brew/sshpass.sh (not an exact match — Windows has
# no sshpass, and OpenSSH Server is the SSH daemon counterpart of macOS's
# built-in Remote Login).
#
# On Windows 10/11, sshd is installed as an optional feature:
#   Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
# The winget package is the Microsoft port.
winget install --source winget --id "Microsoft.OpenSSH.Beta" -e --accept-package-agreements --accept-source-agreements