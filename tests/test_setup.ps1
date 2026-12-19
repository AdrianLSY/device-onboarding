# Run with powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\test_setup.ps1
# Requires Git Bash on Windows. Only the temporary setup.sh below is run.
$ErrorActionPreference = 'Stop'
$launcher = Join-Path (Split-Path -Parent $PSScriptRoot) 'setup.ps1'

# Windows PowerShell 5.1 uses the local ANSI code page for BOM-less scripts.
# On Windows-1252, some UTF-8 emoji bytes turn into PowerShell quote tokens.
$source = [IO.File]::ReadAllText($launcher, [Text.Encoding]::GetEncoding(1252))
$tokens = $errors = $null
$null = [Management.Automation.Language.Parser]::ParseInput($source, [ref]$tokens, [ref]$errors)
if ($errors) { throw ($errors -join [Environment]::NewLine) }
if ($source -match '[^\x00-\x7F]') { throw 'Keep setup.ps1 ASCII for Windows PowerShell 5.1.' }

$root = Join-Path ([IO.Path]::GetTempPath()) ("Adrian's repo " + [guid]::NewGuid())
$null = New-Item -ItemType Directory -Path $root
try {
    $copy = Join-Path $root 'setup.ps1'
    Copy-Item -LiteralPath $launcher -Destination $copy
    [IO.File]::WriteAllText((Join-Path $root 'setup.sh'), 'exit "$TEST_STATUS"' + [char]10)

    # A call to winget would mean an existing Git installation was missed.
    if ($env:OS -eq 'Windows_NT') {
        Set-Content -Path (Join-Path $root 'winget.cmd') -Encoding Ascii -Value '@exit /b 99'
    } else {
        $env:ProgramFiles = Join-Path $root 'Program Files'
        $bin = Join-Path $env:ProgramFiles 'Git/bin'
        $null = New-Item -ItemType Directory -Path $bin -Force
        $null = New-Item -ItemType SymbolicLink -Path (Join-Path $bin 'bash.exe') -Target /bin/bash
        $null = New-Item -ItemType SymbolicLink -Path (Join-Path $root 'winget') -Target /bin/false
    }
    $env:PATH = $root + [IO.Path]::PathSeparator + $env:PATH
    foreach ($code in 0, 37) {
        $env:TEST_STATUS = "$code"
        & $copy
        if ($LASTEXITCODE -ne $code) { throw "Expected exit $code, got $LASTEXITCODE" }
    }
    Write-Host 'PASS: launcher encoding, Bash handoff and exit codes'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
