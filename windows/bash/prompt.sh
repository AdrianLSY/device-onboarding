#!/bin/bash
# bash/prompt.sh — prompt settings for Git Bash
# Sourced from ~/.bashrc through the repo-managed config.

# Git Bash prompt with git branch info
if command -v git &>/dev/null; then
    __git_ps1() {
        local branch
        branch="$(git branch 2>/dev/null | grep '^*' | colrm 1 2)" && printf ' (%s)' "$branch"
    }
fi

# Simple coloured prompt
PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]$(__git_ps1)\$ '