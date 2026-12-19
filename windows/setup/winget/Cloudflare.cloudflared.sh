#!/bin/bash
set -e

winget install --source winget --id "Cloudflare.cloudflared" -e --accept-package-agreements --accept-source-agreements
