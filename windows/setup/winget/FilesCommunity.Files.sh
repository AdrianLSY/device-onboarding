#!/bin/bash
set -e

# Files: a modern file explorer for Windows with tabs, dual pane, and
# customisable columns. Counterpart of the macOS Finder enhancements
# (macos/setup/tweak/finder.sh). While the tweak configures the built-in
# Windows Explorer, Files provides a tabbed, multi-pane replacement.
winget install --source winget --id "FilesCommunity.Files" -e --accept-package-agreements --accept-source-agreements