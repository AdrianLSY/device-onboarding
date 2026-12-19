#!/bin/bash
set -e

# Git for Windows — includes Git Bash (MSYS2-based bash), git-gui, gitk, and
# SSH client. This is the prerequisite for the entire Windows bootstrap, since
# the bootstrap runs from Git Bash. The preflight check in setup.sh assumes Git
# Bash is already running, so this is a convenience for the winget module to
# upgrade it, or for a re-run.
winget install --source winget --id "Git.Git" -e --accept-package-agreements --accept-source-agreements