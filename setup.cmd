@echo off
REM setup.cmd — double-clickable Windows bootstrap launcher.
REM Calls setup.ps1 with execution policy bypass so you don't need to
REM run Set-ExecutionPolicy or use PowerShell's right-click "Run with PowerShell".
REM
REM Double-click this file in Explorer, or run from cmd:
REM   setup.cmd

cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
pause