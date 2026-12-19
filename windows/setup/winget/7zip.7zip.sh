#!/bin/bash
set -e

# 7-Zip: file archiver with high compression ratio. Counterpart of macOS's
# built-in Archive Utility and The Unarchiver (not in brew list but common).
winget install --source winget --id "7zip.7zip" -e --accept-package-agreements --accept-source-agreements