#!/bin/bash
set -e

# Windows scheduled task that runs winget upgrade hourly (like the macOS launchd
# agent in macos/setup/tweak/update-schedule.sh).
#
# Uses schtasks.exe to create a task under the current user that:
#   - Runs every hour (when the machine is on)
#   - Runs winget upgrade for the UPGRADE_INSTALLED packages
#   - Logs to $HOME\.update-schedule.log

TASK_NAME="DeviceOnboarding-UpdateCheck"
LOG_FILE="$HOME/.update-schedule.log"
PWRSHELL="powershell.exe -NoProfile -NonInteractive -Command"

# The PowerShell script that schtasks will run
PS_SCRIPT='
$logFile = "'"$LOG_FILE"'"
$stampDir = "$env:USERPROFILE\.cache\update-schedule"
$null = New-Item -ItemType Directory -Path $stampDir -Force
$lastSuccess = "$stampDir\last_success"
$lastAttempt = "$stampDir\last_attempt"
$window = 3600
$retry = 600

function age($f) {
    if (Test-Path $f) { [int]((Get-Date) - (Get-Item $f).LastWriteTime).TotalSeconds }
    else { 999999999 }
}

if ((age $lastSuccess) -lt $window) { exit 0 }
if ((age $lastAttempt) -lt $retry)  { exit 0 }

$ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
"[$ts] update-schedule: starting run" | Out-File -Append $logFile
$null = New-Item -ItemType File -Path $lastAttempt -Force

try {
    $log = winget upgrade --id Anomaly.OpenCode.Desktop -e --accept-package-agreements --accept-source-agreements 2>&1
    $log | Out-File -Append $logFile
    $null = New-Item -ItemType File -Path $lastSuccess -Force
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "[$ts] update-schedule: success" | Out-File -Append $logFile
} catch {
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "[$ts] update-schedule: failed: $_" | Out-File -Append $logFile
}
'

# Remove the old task if it exists
schtasks /DELETE /TN "$TASK_NAME" /F 2>/dev/null || true

# Create the task: run hourly, only when user is logged on
schtasks /CREATE \
    /TN "$TASK_NAME" \
    /SC HOURLY \
    /TR "$PWRSHELL \"$PS_SCRIPT\"" \
    /IT \
    /F \
    /RL HIGHEST \
    >/dev/null 2>&1 || {
    echo "⚠️  update-schedule: could not create the scheduled task (may need admin rights)."
    echo "    Run from an elevated Git Bash or add the task manually:"
    echo "    schtasks /CREATE /TN \"$TASK_NAME\" /SC HOURLY /TR \"$PWRSHELL ...\" /IT /F /RL HIGHEST"
    exit 0
}

echo "✅ update-schedule: installed hourly winget upgrade task ($TASK_NAME)."
echo "    Log: $LOG_FILE"