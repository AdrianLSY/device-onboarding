#!/bin/bash
set -e

# Git Bash profile setup: write ~/.bash_profile and ~/.bashrc to source the
# repo's shell configs. Counterpart of macos/setup/tweak/zsh.sh.
#
# Git Bash runs as a login shell, so ~/.bash_profile is sourced once at login;
# ~/.bashrc is sourced by each interactive non-login subshell. The profile
# sources the rc, and the rc sources the tracked shell configs.
#
# Repo root is three levels up (windows/setup/tweak/ -> device-onboarding/).
# shellcheck source=lib/link.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/lib/link.sh"

# Desired ~/.bash_profile content
BASH_PROFILE_CONTENT='# Written by device-onboarding windows/setup/tweak/bash-profile.sh
# Git Bash login shell: source the rc file for interactive behaviour.
if [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi
'

# Desired ~/.bashrc content
BASHRC_CONTENT='# Written by device-onboarding windows/setup/tweak/bash-profile.sh
# Git Bash interactive shell.

# Source repo-managed shell configs from ~/.config/bash/
for f in "$HOME/.config/bash"/{aliases,env,prompt,path}.sh; do
    [ -f "$f" ] && . "$f"
done
'

# Backup-then-write helper
write_if_different() {
    local file="$1" content="$2"
    if [ ! -f "$file" ] || [ "$(cat "$file")" != "$content" ]; then
        if [ -e "$file" ] || [ -L "$file" ]; then
            local bak
            bak="$(_link_backup_path "$file")"
            mv "$file" "$bak"
            echo "bash-profile: backed up $file -> $bak"
        fi
        printf '%s' "$content" > "$file"
        echo "bash-profile: wrote $file"
    else
        echo "bash-profile: $file already correct; nothing changed."
    fi
}

write_if_different "$HOME/.bash_profile" "$BASH_PROFILE_CONTENT"
write_if_different "$HOME/.bashrc" "$BASHRC_CONTENT"