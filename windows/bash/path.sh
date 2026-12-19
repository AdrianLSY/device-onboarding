#!/bin/bash
# bash/path.sh — PATH additions for Git Bash
# Sourced from ~/.bashrc through the repo-managed config.

# Add common Windows tool locations to PATH
for dir in \
    "/c/Program Files/NodeJS" \
    "/c/Program Files/PuTTY" \
    "/c/Program Files/Git/bin" \
    "/c/Program Files/Git/usr/bin" \
    "$HOME/AppData/Local/Microsoft/WindowsApps" \
    "$HOME/.dotfiles/windows/bin" \
; do
    if [ -d "$dir" ]; then
        case ":$PATH:" in
            *":$dir:"*) ;;
            *) export PATH="$dir:$PATH" ;;
        esac
    fi
done