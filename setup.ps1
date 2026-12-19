# setup.ps1 — Windows bootstrap entry point.
#
# Windows ships no bash, so this PowerShell script:
#   1. Ensures Git for Windows (which provides Git Bash / MSYS2) is installed.
#   2. Ensures Developer Mode is on (needed for native symlinks).
#   3. Runs setup.sh inside Git Bash.
#
# Run from PowerShell as your normal user (not admin — setup.sh refuses root):
#   powershell -ExecutionPolicy Bypass -File setup.ps1
# or right-click and "Run with PowerShell".

$ErrorActionPreference = "Stop"

Write-Host "🔧 Windows bootstrap (PowerShell launcher)" -ForegroundColor Cyan

# --- 1. Ensure winget is available ---
$winget = Get-Command "winget" -ErrorAction SilentlyContinue
if (-not $winget) {
    Write-Host "🔴 winget not found. Install the App Installer from the Microsoft Store, then re-run." -ForegroundColor Red
    exit 1
}

# --- 2. Ensure Git for Windows is installed ---
$gitBash = "$env:ProgramFiles\Git\bin\bash.exe"
$gitBashAlt = "${env:ProgramFiles(x86)}\Git\bin\bash.exe"
$hasGit = Test-Path $gitBash -or (Test-Path $gitBashAlt)

if (-not $hasGit) {
    Write-Host "📥 Git for Windows not found — installing via winget..." -ForegroundColor Yellow
    winget install --id "Git.Git" -e --accept-package-agreements --accept-source-agreements
    # Refresh PATH so we find bash in this session
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
    # Re-check
    if (Test-Path $gitBash) {
        Write-Host "🟢 Git for Windows installed." -ForegroundColor Green
    } elseif (Test-Path $gitBashAlt) {
        $gitBash = $gitBashAlt
        Write-Host "🟢 Git for Windows installed (x86 path)." -ForegroundColor Green
    } else {
        Write-Host "🔴 Git for Windows installed but bash.exe not found at expected paths." -ForegroundColor Red
        Write-Host "   Check $env:ProgramFiles\Git\bin\bash.exe"
        exit 1
    }
} else {
    Write-Host "🟢 Git for Windows is already installed." -ForegroundColor Green
}

# --- 3. Ensure Developer Mode (native symlinks) ---
# Check if we can create a native symlink without elevation.
$testDir = Join-Path $env:TEMP "dotfiles-symlink-test"
Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
$null = New-Item -ItemType Directory -Path $testDir -Force
$testTarget = Join-Path $testDir "target"
$testLink = Join-Path $testDir "link"
$null = New-Item -ItemType File -Path $testTarget -Force

try {
    $null = New-Item -ItemType SymbolicLink -Path $testLink -Target $testTarget -ErrorAction Stop
    Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "🟢 Native symlinks work (Developer Mode is on)." -ForegroundColor Green
} catch {
    Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "⚠️  Native symlinks are not available." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "   Enable Developer Mode to create native symlinks without admin rights:" -ForegroundColor White
    Write-Host "   Settings → Privacy & security → For developers → Developer Mode" -ForegroundColor White
    Write-Host "   (or run PowerShell as Admin and the script will try to enable it)."
    Write-Host ""
    $choice = Read-Host "   Press Enter to continue anyway, or type 'e' to exit"
    if ($choice -eq 'e') { exit 1 }
}

# --- 4. Resolve the repo directory ---
$repoDir = Split-Path -Parent $PSCommandPath
if (-not $repoDir) { $repoDir = Get-Location }

Write-Host "🚀 Running setup.sh from $repoDir" -ForegroundColor Cyan
Write-Host ""

# --- 5. Run setup.sh in Git Bash ---
# Git Bash runs as a login shell; pass the repo dir so it can cd there.
# MSYS=winsymlinks:nativestrict ensures ln -s creates native symlinks.
$env:MSYS = "winsymlinks:nativestrict"
& $gitBash --login -c "cd '$repoDir' && exec bash setup.sh"

$exitCode = $LASTEXITCODE
if ($exitCode -eq 0) {
    Write-Host "✅ Bootstrap complete!" -ForegroundColor Green
} else {
    Write-Host "🔴 Bootstrap exited with code $exitCode" -ForegroundColor Red
}

exit $exitCode