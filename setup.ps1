# Windows bootstrap. Keep this file ASCII for Windows PowerShell 5.1.
# Run as your normal user from the repo directory:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1

$ErrorActionPreference = 'Stop'

function Find-GitBash {
    # Check both system locations even when running 32-bit PowerShell.
    $roots = @($env:ProgramW6432, $env:ProgramFiles, ${env:ProgramFiles(x86)})
    if ($env:LOCALAPPDATA) {
        $roots += Join-Path $env:LOCALAPPDATA 'Programs'
    }
    foreach ($root in $roots) {
        if (-not $root) { continue }
        $path = Join-Path $root 'Git\bin\bash.exe'
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            return $path
        }
    }
}

$setup = Join-Path $PSScriptRoot 'setup.sh'
if (-not (Test-Path -LiteralPath $setup -PathType Leaf)) {
    Write-Host "Cannot find $setup. Run setup.ps1 from a complete copy of the repo." -ForegroundColor Red
    exit 1
}

$winget = Get-Command winget -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1
if (-not $winget) {
    Write-Host 'winget not found. Install App Installer from the Microsoft Store and retry.' -ForegroundColor Red
    exit 1
}

$gitBash = Find-GitBash
if (-not $gitBash) {
    Write-Host 'Installing Git for Windows with winget...' -ForegroundColor Yellow
    & $winget.Source install --id Git.Git -e --accept-package-agreements --accept-source-agreements
    $installCode = $LASTEXITCODE
    if ($installCode -ne 0) {
        Write-Host "Git for Windows installation failed with code $installCode." -ForegroundColor Red
        exit $installCode
    }
    $gitBash = Find-GitBash
    if (-not $gitBash) {
        Write-Host 'Git Bash was not found under Program Files or LocalAppData\Programs after installation.' -ForegroundColor Red
        exit 1
    }
}

# setup.sh checks native symlinks in Git Bash before deploying anything.
# Pass the script as one argument so spaces and apostrophes stay literal.
Write-Host "Running $setup with $gitBash" -ForegroundColor Cyan
$previousMsys = $env:MSYS
try {
    $env:MSYS = 'winsymlinks:nativestrict'
    & $gitBash --login ($setup.Replace('\', '/'))
    $exitCode = $LASTEXITCODE
} finally {
    $env:MSYS = $previousMsys
}
exit $exitCode
