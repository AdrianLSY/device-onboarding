#!/bin/bash
set -e

# PowerShell 7 (pwsh.exe), the cross-platform shell. macOS has no brew equivalent
# because macOS ships with zsh; Windows ships Windows PowerShell 5.1, and pwsh 7
# is the modern replacement with parallel runspaces, ternary, and native `&&`/`||`.
# Some tweaks call pwsh for registry and system settings.
winget install --source winget --id "Microsoft.PowerShell" -e --accept-package-agreements --accept-source-agreements