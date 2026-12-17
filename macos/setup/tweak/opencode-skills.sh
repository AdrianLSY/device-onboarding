#!/bin/bash
set -e

# Also run by the Linux wrapper. Keep this portable and leave app config intact.
if ! command -v opencode >/dev/null 2>&1; then
    echo "OpenCode is not installed; skipping shared skill registration."
    exit 0
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
python3 "$REPO_ROOT/lib/opencode/install_skills.py"
