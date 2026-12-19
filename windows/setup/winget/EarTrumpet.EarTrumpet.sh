#!/bin/bash
set -e

# EarTrumpet: per-app volume mixer for Windows, replacing the system volume
# flyout. Counterpart of no single macOS app but fills the gap of fine-grained
# per-application audio control that macOS has natively.
winget install --source winget --id "EarTrumpet.EarTrumpet" -e --accept-package-agreements --accept-source-agreements