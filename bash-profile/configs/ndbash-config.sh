#!/usr/bin/env bash
# Bash Profile Configuration
# Enhanced with git, node, zoxide, and developer utilities
# Bash equivalent of ../../powershell-profile/configs/ndpowershell-config.ps1
#
# Usage: add this line to your ~/.bashrc:
#   source "/path/to/shell-profiles/bash-profile/configs/ndbash-config.sh"
#
# Env options:
#   NDBASH_REPO_BASE      base dir for `repo` (default ~/Repos, or /mnt/d/Documents/Repos on WSL)
#   NDBASH_NO_FASTFETCH=1 skip the startup system-info banner
#   NDBASH_LOGO=<name>    fastfetch logo to use (see `fastfetch --list-logos`);
#                         default: the distro's own, classic `ubuntu_old` on Ubuntu
#   NDBASH_SKIP_DEPS=1    never run the dependency installer automatically
#   NDBASH_INSTALL_FONT=1 also install the FiraCode Nerd Font (see ndbash-deps.sh)

# Refuse to run as a standalone script - aliases/exports only survive if sourced.
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "ndbash-config.sh must be sourced, not executed." >&2
    echo "Add this to your ~/.bashrc instead:" >&2
    echo "  source \"$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/ndbash-config.sh\"" >&2
    exit 1
fi

NDBASH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHPROF_ROOT="$(cd "$NDBASH_DIR/../.." && pwd)"
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# Everything below is for interactive shells only - keep scripts, scp and
# `ssh host cmd` free of prompts, banners and installers.
[[ $- == *i* ]] || return 0

# ============================================================================
# Dependencies - installed once, tracked by a marker file
# ============================================================================
NDBASH_DEPS_MARKER="${XDG_STATE_HOME:-$HOME/.local/state}/ndbash/deps-done"

# Re-run the dependency installer (e.g. after a failed first run).
ndbash-update() { bash "$NDBASH_DIR/ndbash-deps.sh" --force; hash -r; }

if [[ ! -f "$NDBASH_DEPS_MARKER" && -z "${NDBASH_SKIP_DEPS:-}" ]]; then
    echo "First run: installing shell-profile dependencies..."
    bash "$NDBASH_DIR/ndbash-deps.sh"
    hash -r
fi

# ============================================================================
# Prompt & Display
# ============================================================================

# Initialize Starship with custom theme
export STARSHIP_CONFIG="$NDBASH_DIR/starship.toml"
if command -v starship &>/dev/null; then
    eval "$(starship init bash)"
fi

# Initialize zoxide for smart directory jumping
if command -v zoxide &>/dev/null; then
    eval "$(zoxide init bash)"
fi

# Display system info once per login (not in every nested shell / tmux pane)
NDBASH_FASTFETCH_CONFIG="$SHPROF_ROOT/shared/fastfetch-config.jsonc"
if [[ -z "${NDBASH_NO_FASTFETCH:-}" && "${SHLVL:-1}" -le 1 ]] && command -v fastfetch &>/dev/null; then
    _ndbash_ff_args=()
    [[ -f "$NDBASH_FASTFETCH_CONFIG" ]] && _ndbash_ff_args+=(--config "$NDBASH_FASTFETCH_CONFIG")
    # Built-in ASCII logo. Ubuntu's current one is sparse and hard to read, so
    # use the classic dense circle in Ubuntu orange. NDBASH_LOGO overrides it
    # with any name from `fastfetch --list-logos`.
    # shellcheck source=/dev/null  # /etc/os-release is the host's, not ours
    if [[ -n "${NDBASH_LOGO:-}" ]]; then
        _ndbash_ff_args+=(--logo "$NDBASH_LOGO")
    elif [[ "$( . /etc/os-release 2>/dev/null && echo "${ID:-}" )" == ubuntu ]]; then
        _ndbash_ff_args+=(--logo ubuntu_old --logo-color-1 '38;2;233;84;32')
    fi
    fastfetch "${_ndbash_ff_args[@]}"
    unset _ndbash_ff_args
fi

# ============================================================================
# Readline Configuration (bash's PSReadLine equivalent)
# ============================================================================
HISTCONTROL=ignoredups:erasedups
HISTSIZE=5000
HISTFILESIZE=10000
shopt -s histappend
bind 'set show-all-if-ambiguous on'
bind '"\t": menu-complete'
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'
# Ctrl+D delete-char-or-exit is bash's default behavior already.

# ============================================================================
# Git Aliases & Functions
# ============================================================================
g() { git "$@"; }
alias gs='git status'
alias gl='git log'
alias gp='git push'
alias gpl='git pull'
alias gc='git commit'
alias gco='git checkout'
alias ga='git add'
alias gd='git diff'
alias gb='git branch'

# Tab completion for the git aliases. bash-completion lazy-loads git's
# completion, so source it explicitly if __git_complete isn't defined yet.
if ! declare -F __git_complete &>/dev/null; then
    for _ndbash_gc in /usr/share/bash-completion/completions/git /etc/bash_completion.d/git; do
        # shellcheck disable=SC1090
        [[ -f "$_ndbash_gc" ]] && source "$_ndbash_gc" && break
    done
    unset _ndbash_gc
fi
if declare -F __git_complete &>/dev/null; then
    __git_complete g   __git_main
    __git_complete gl  _git_log
    __git_complete gp  _git_push
    __git_complete gpl _git_pull
    __git_complete gc  _git_commit
    __git_complete gco _git_checkout
    __git_complete ga  _git_add
    __git_complete gd  _git_diff
    __git_complete gb  _git_branch
fi

# Git branch switcher with filtering
gbb() {
    local pattern="${1:-}"
    local branches=()
    mapfile -t branches < <(git branch --list "*${pattern}*" --format='%(refname:short)')
    if [[ ${#branches[@]} -eq 1 ]]; then
        git checkout "${branches[0]}"
    elif [[ ${#branches[@]} -gt 1 ]]; then
        if command -v fzf &>/dev/null; then
            local selected
            selected=$(printf '%s\n' "${branches[@]}" | fzf --prompt="Select branch> ")
            [[ -n "$selected" ]] && git checkout "$selected"
        else
            local b
            select b in "${branches[@]}"; do
                [[ -n "$b" ]] && git checkout "$b"
                break
            done
        fi
    else
        echo "No branches found matching: $pattern"
    fi
}

# ============================================================================
# Directory Navigation
# ============================================================================
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# Quick repo navigation
repo() {
    local repo_base="${NDBASH_REPO_BASE:-$HOME/Repos}"
    [[ -z "${NDBASH_REPO_BASE:-}" && -d /mnt/d/Documents/Repos ]] && repo_base="/mnt/d/Documents/Repos"
    if [[ -n "${1:-}" ]]; then
        if [[ -d "$repo_base/$1" ]]; then
            cd "$repo_base/$1" || return
        else
            echo "Repo not found: $1"
        fi
    else
        cd "$repo_base" || return
        command ls -d -- */
    fi
}

# ============================================================================
# Node.js & npm Utilities
# ============================================================================
npm-scripts() {
    if [[ -f package.json ]]; then
        if command -v jq &>/dev/null; then
            jq '.scripts' package.json
        else
            node -e "console.log(JSON.stringify(require('./package.json').scripts, null, 2))"
        fi
    else
        echo "No package.json found"
    fi
}

nr() {
    if [[ -n "${1:-}" ]]; then npm run "$1"; else npm run; fi
}

# ============================================================================
# General Utilities
# ============================================================================
# ll/la include dotfiles, matching PowerShell's `Get-ChildItem -Force`.
if command -v eza &>/dev/null; then
    alias ll='eza -la --icons --group-directories-first'
    alias la='eza -a --icons --group-directories-first'
    alias ls='eza --icons --group-directories-first'
else
    alias ll='ls -alF'
    alias la='ls -A'
fi
alias c='clear'

# Create and enter new directory
mkcd() { mkdir -p -- "$1" && cd -- "$1" || return; }

# Update file timestamp (touch, Unix-native but kept for naming parity)
filestamp() { touch -- "$1"; }

# Search command history
history-search() { history | grep -i -- "$1" | tail -20; }

# Open current directory in VS Code
code-here() { code .; }

printf '\033[32m\xe2\x9c\x93 Profile loaded successfully\033[0m\n'
