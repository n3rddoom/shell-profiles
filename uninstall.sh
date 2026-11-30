#!/usr/bin/env bash
# Remove the shell-profiles bash profile.
#
# Usage:
#   bash uninstall.sh           # remove the source line from ~/.bashrc
#   bash uninstall.sh --purge   # ...and delete the clone and install marker
#
# Tools installed into ~/.local/bin (starship, zoxide, eza, fastfetch) and the
# FiraCode font are left in place; delete them by hand if you want them gone.
set -euo pipefail

INSTALL_DIR="${SHPROF_INSTALL_DIR:-$HOME/.local/share/shell-profiles}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/ndbash"
BASHRC="$HOME/.bashrc"

if [[ -f "$BASHRC" ]] && grep -qE 'ndbash-config\.sh|^# shell-profiles bash profile$' "$BASHRC"; then
    cp "$BASHRC" "$BASHRC.shprof.bak"
    grep -vE 'bash-profile/configs/ndbash-config\.sh|^# shell-profiles bash profile$' "$BASHRC.shprof.bak" > "$BASHRC"
    echo "Removed shell-profiles lines from $BASHRC (backup: $BASHRC.shprof.bak)"
else
    echo "$BASHRC does not source ndbash-config.sh; nothing to remove."
fi

if [[ "${1:-}" == "--purge" ]]; then
    rm -rf "$STATE_DIR"
    if [[ -d "$INSTALL_DIR/.git" ]]; then
        rm -rf "$INSTALL_DIR"
        echo "Deleted $INSTALL_DIR"
    fi
fi

echo "Done. Open a new shell to finish."
