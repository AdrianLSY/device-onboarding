#!/bin/bash
set -e

# Everything: instant file search for Windows by indexing filenames.
# Counterpart of macOS's built-in Spotlight (which Raycast wraps on macOS).
# On Windows, Everything provides near-instant file search through a tiny
# index that updates in real time.
winget install --source winget --id "voidtools.Everything" -e --accept-package-agreements --accept-source-agreements