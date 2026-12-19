#!/bin/bash
set -e

# GitHub multi-account for Git Bash on Windows. Git Bash never loads the
# interactive zsh or fish wrapper, so this tweak writes a bash function that
# shadows `git` for clone/submodule, parses the remote, and stamps the right
# key and identity. It also calls the shared lib/git-multi-account.sh for the
# ssh config and includeIfs that cover non-interactive git (Claude Code,
# scripts).
#
# Repo root is three levels up (windows/setup/tweak/ -> device-onboarding/).
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

# shellcheck source=lib/git-multi-account.sh
. "$REPO_ROOT/lib/git-multi-account.sh"

# --- Write the bash git wrapper ---
# The wrapper lives in ~/.config/bash/git-wrapper.sh so it can be sourced
# by ~/.bashrc without being mixed into the aliases/env files.
WRAPPER_DIR="$HOME/.config/bash"
mkdir -p "$WRAPPER_DIR"
WRAPPER="$WRAPPER_DIR/git-wrapper.sh"

# Read the two account names and their keys from the bash helper, matching
# the shell this tweak already runs under.
WORK_ACCOUNT="$GMA_WORK_ACCOUNT"
PERSONAL_ACCOUNT="$GMA_PERSONAL_ACCOUNT"

# Key paths are derived the same way as the zsh/fish wrappers. On Windows
# SSH keys live under $HOME/.ssh/ with a .pub counterpart.
work_key="$HOME/.ssh/id_ed25519_$WORK_ACCOUNT"
personal_key="$HOME/.ssh/id_ed25519_$PERSONAL_ACCOUNT"

# Emails and signing keys
work_email="adrian.low@rooftop.my"
personal_email="adrian.low.sy@gmail.com"
work_signing="$work_key"
personal_signing="$personal_key"

cat > "$WRAPPER" <<'WRAPPEREOF'
# Git wrapper for Windows/Git Bash: shadows `git` to select the right SSH key
# and identity per GitHub account. Written by device-onboarding's git-multi-account.sh.

__git_ssh_key_for_account() {
    case "$1" in
        Adrian-LSY) printf '%s\n' "$HOME/.ssh/id_ed25519_Adrian-LSY" ;;
        AdrianLSY)  printf '%s\n' "$HOME/.ssh/id_ed25519_AdrianLSY"  ;;
        *)          return 1 ;;
    esac
}

__git_email_for_account() {
    case "$1" in
        Adrian-LSY) printf '%s\n' 'adrian.low@rooftop.my' ;;
        AdrianLSY)  printf '%s\n' 'adrian.low.sy@gmail.com'  ;;
        *)          return 1 ;;
    esac
}

__git_signingkey_for_account() {
    __git_ssh_key_for_account "$1"
}

# Resolve which account owns a GitHub remote URL.
__git_resolve_account() {
    local url="$1"
    case "$url" in
        *github.com*AdrianLSY*|*github.com*adrianlsy*)
            printf '%s\n' 'AdrianLSY' ;;
        *github.com*Adrian-LSY*|*github.com*adrian-lsy*)
            printf '%s\n' 'Adrian-LSY' ;;
        *)
            # Default to the work account for github.com without a known personal path
            printf '%s\n' 'Adrian-LSY' ;;
    esac
}

# Re-stamp the current repo with the given account's identity and signing config.
ghs() {
    local account="${1:-}"
    if [ -z "$account" ]; then
        account="$(__git_resolve_account "$(git remote get-url origin 2>/dev/null)")"
    fi
    local key email signing
    key="$(__git_ssh_key_for_account "$account")" || {
        echo "ghs: unknown account '$account'" >&2
        return 1
    }
    email="$(__git_email_for_account "$account")"
    signing="$(__git_signingkey_for_account "$account")"
    git config core.sshCommand "ssh -i $key -o IdentitiesOnly=yes"
    git config user.email "$email"
    git config user.name "${account%-*}"  # drop the -XXX suffix
    git config user.signingkey "$signing"
    git config gpg.format ssh
    git config commit.gpgsign true
    echo "ghs: stamped $account identity on $(git rev-parse --show-toplevel 2>/dev/null || pwd)"
}

# Shadow git for clone/submodule operations
git() {
    case "${1:-}" in
        clone|submodule)
            local account
            # Collect all args to find the URL
            local args=("$@")
            local url=""
            for arg in "${args[@]}"; do
                case "$arg" in
                    *github.com*) url="$arg" ;;
                esac
            done
            account="$(__git_resolve_account "$url")"
            local key email signing
            key="$(__git_ssh_key_for_account "$account")"
            email="$(__git_email_for_account "$account")"
            signing="$(__git_signingkey_for_account "$account")"

            # Run the real git command with GIT_SSH_COMMAND set
            local gsc="ssh -i $key -o IdentitiesOnly=yes"
            local status
            GIT_SSH_COMMAND="$gsc" command git "${args[@]}"; status=$?
            [ "$status" -ne 0 ] && return "$status"

            # Stamp the cloned repo's identity
            if [ "$1" = "clone" ]; then
                local repo_dir
                # Find the last positional arg that is not a flag
                repo_dir="${args[${#args[@]}-1]}"
                case "$repo_dir" in
                    -*|/*|~*) ;;  # not a plain dir name
                    *)
                        # Extract the repo name from the URL
                        local repo_name="${url##*/}"
                        repo_name="${repo_name%.git}"
                        repo_dir="$repo_name"
                        ;;
                esac
                [ -d "$repo_dir/.git" ] || repo_dir="."
                if [ -d "$repo_dir/.git" ]; then
                    ( cd "$repo_dir" &&
                      command git config core.sshCommand "$gsc" &&
                      command git config user.email "$email" &&
                      command git config user.name "${account%-*}" &&
                      command git config user.signingkey "$signing" &&
                      command git config gpg.format ssh &&
                      command git config commit.gpgsign true )
                fi
            fi
            return 0
            ;;
        *)
            command git "$@"
            ;;
    esac
}
WRAPPEREOF

echo "git-multi-account: wrote $WRAPPER"

# --- Source the wrapper from ~/.bashrc ---
BASHRC="$HOME/.bashrc"
WRAPPER_LINE=". \"\$HOME/.config/bash/git-wrapper.sh\""
if [ -f "$BASHRC" ] && grep -qF "$WRAPPER_LINE" "$BASHRC"; then
    echo "git-multi-account: ~/.bashrc already sources git-wrapper.sh"
else
    if [ -f "$BASHRC" ]; then
        # shellcheck source=lib/link.sh  (only for _link_backup_path)
        . "$REPO_ROOT/lib/link.sh"
        local bak
        bak="$(_link_backup_path "$BASHRC")"
        cp -p "$BASHRC" "$bak"
        echo "git-multi-account: backed up $BASHRC -> $bak"
    fi
    printf '\n%s\n' "$WRAPPER_LINE" >> "$BASHRC"
    echo "git-multi-account: added git-wrapper.sh source to ~/.bashrc"
fi

# --- Call the shared library for ssh config and includeIfs ---
# Git Bash reports as SHELL/bash; the wrapper path passed is the one we just wrote.
git_multi_account bash "$WRAPPER"