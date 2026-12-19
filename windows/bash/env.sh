#!/bin/bash
# bash/env.sh — environment variables for Git Bash
# Sourced from ~/.bashrc through the repo-managed config.

# Add ~/.local/bin to PATH for uv-installed tools
if [ -d "$HOME/.local/bin" ]; then
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) export PATH="$HOME/.local/bin:$PATH" ;;
    esac
fi

# Add user's npm global bin
NPM_GLOBAL="$(npm config get prefix 2>/dev/null)/bin"
if [ -n "$NPM_GLOBAL" ] && [ -d "$NPM_GLOBAL" ]; then
    case ":$PATH:" in
        *":$NPM_GLOBAL:"*) ;;
        *) export PATH="$NPM_GLOBAL:$PATH" ;;
    esac
fi

# Node.js from Program Files
if [ -d "/c/Program Files/nodejs" ]; then
    case ":$PATH:" in
        *":/c/Program Files/nodejs:"*) ;;
        *) export PATH="/c/Program Files/nodejs:$PATH" ;;
    esac
fi

# Set EDITOR
EDITOR="code -w"
export EDITOR

# Make Windows commands available in lowercase
alias pwsh=pwsh.exe