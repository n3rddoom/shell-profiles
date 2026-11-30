#!/usr/bin/env bash
# Dependency installer for ndbash-config.sh (Debian/Ubuntu, amd64/arm64).
#
# Installs pinned releases of starship, zoxide, eza and fastfetch into
# ~/.local/bin (no sudo needed for those), plus git/curl via apt if missing.
# The FiraCode Nerd Font is only installed when a local display is present or
# NDBASH_INSTALL_FONT=1 - fonts render on the machine you connect *from*, so
# headless servers/LXCs don't need it.
#
# Run directly:   bash ndbash-deps.sh [--force]
# From a shell:   ndbash-update
#
# --force reinstalls every tool even if it is already on PATH.
#
# Version overrides (env): NDBASH_STARSHIP_VERSION, NDBASH_ZOXIDE_VERSION,
# NDBASH_EZA_VERSION, NDBASH_FASTFETCH_VERSION, NDBASH_NERDFONT_VERSION
set -uo pipefail

STARSHIP_VERSION="${NDBASH_STARSHIP_VERSION:-1.27.0}"
ZOXIDE_VERSION="${NDBASH_ZOXIDE_VERSION:-0.10.0}"
EZA_VERSION="${NDBASH_EZA_VERSION:-0.23.5}"
FASTFETCH_VERSION="${NDBASH_FASTFETCH_VERSION:-2.72.0}"
NERDFONT_VERSION="${NDBASH_NERDFONT_VERSION:-3.5.1}"

BIN_DIR="$HOME/.local/bin"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/ndbash"
MARKER="$STATE_DIR/deps-done"

FORCE=0
[[ "${1:-}" == "--force" ]] && FORCE=1

failures=()

privileged() {
    if [[ "$(id -u)" -eq 0 ]]; then
        "$@"
    elif command -v sudo &>/dev/null; then
        sudo "$@"
    else
        echo "Need root for: $* (no sudo available)" >&2
        return 1
    fi
}

apt_install() {
    local missing=() pkg
    for pkg in "$@"; do
        dpkg -s "$pkg" &>/dev/null || missing+=("$pkg")
    done
    [[ ${#missing[@]} -eq 0 ]] && return 0
    if ! command -v apt-get &>/dev/null; then
        echo "apt-get not found; install manually: ${missing[*]}" >&2
        return 1
    fi
    echo "Installing apt packages: ${missing[*]}"
    privileged apt-get update -qq && privileged apt-get install -y "${missing[@]}"
}

need() {
    [[ $FORCE -eq 1 ]] && return 0
    ! command -v "$1" &>/dev/null
}

# Download a release archive, extract it, and copy the named binary to BIN_DIR.
# Binary is located by name so archive layout changes don't break the install.
install_from_tarball() {
    local name="$1" url="$2" tmp bin
    tmp=$(mktemp -d)
    echo "Installing $name from $url"
    if curl -fsSL "$url" -o "$tmp/archive.tar.gz" && tar -xzf "$tmp/archive.tar.gz" -C "$tmp"; then
        # -perm: skip same-named non-executables such as shell completion files.
        bin=$(find "$tmp" -type f -name "$name" -perm -u=x | head -n1)
        if [[ -n "$bin" ]]; then
            install -m 0755 "$bin" "$BIN_DIR/$name"
            rm -rf "$tmp"
            return 0
        fi
    fi
    rm -rf "$tmp"
    echo "Failed to install $name" >&2
    failures+=("$name")
    return 1
}

case "$(uname -m)" in
    x86_64|amd64)  ARCH=x86_64 ;;
    aarch64|arm64) ARCH=aarch64 ;;
    *) ARCH="" ;;
esac

mkdir -p "$BIN_DIR" "$STATE_DIR"

apt_install curl git || failures+=(apt)

if [[ -z "$ARCH" ]]; then
    echo "Unsupported architecture $(uname -m); install starship/zoxide/eza/fastfetch manually." >&2
    failures+=(arch)
else
    if need starship; then
        install_from_tarball starship \
            "https://github.com/starship/starship/releases/download/v${STARSHIP_VERSION}/starship-${ARCH}-unknown-linux-musl.tar.gz"
    fi

    if need zoxide; then
        install_from_tarball zoxide \
            "https://github.com/ajeetdsouza/zoxide/releases/download/v${ZOXIDE_VERSION}/zoxide-${ZOXIDE_VERSION}-${ARCH}-unknown-linux-musl.tar.gz"
    fi

    if need eza; then
        # eza ships a static musl build for x86_64 only.
        eza_target="x86_64-unknown-linux-musl"
        [[ "$ARCH" == aarch64 ]] && eza_target="aarch64-unknown-linux-gnu"
        install_from_tarball eza \
            "https://github.com/eza-community/eza/releases/download/v${EZA_VERSION}/eza_${eza_target}.tar.gz"
    fi

    if need fastfetch; then
        ff_arch="amd64"
        [[ "$ARCH" == aarch64 ]] && ff_arch="aarch64"
        # "polyfilled" builds run on older glibc (Debian 11 era containers).
        install_from_tarball fastfetch \
            "https://github.com/fastfetch-cli/fastfetch/releases/download/${FASTFETCH_VERSION}/fastfetch-linux-${ff_arch}-polyfilled.tar.gz"
    fi
fi

if [[ "${NDBASH_INSTALL_FONT:-}" == 1 || -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]]; then
    font_dir="$HOME/.local/share/fonts/FiraCodeNerdFont"
    if [[ $FORCE -eq 1 ]] || ! compgen -G "$font_dir/*.ttf" &>/dev/null; then
        if apt_install unzip fontconfig; then
            echo "Installing FiraCode Nerd Font v${NERDFONT_VERSION}..."
            mkdir -p "$font_dir"
            tmp=$(mktemp -d)
            if curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/download/v${NERDFONT_VERSION}/FiraCode.zip" -o "$tmp/FiraCode.zip" \
                && unzip -oq "$tmp/FiraCode.zip" -d "$font_dir"; then
                fc-cache -f "$font_dir" &>/dev/null
            else
                failures+=(font)
            fi
            rm -rf "$tmp"
        else
            failures+=(font)
        fi
    fi
fi

# Always write the marker so a failed install doesn't retry (and prompt for
# sudo) on every new shell. Re-run with `ndbash-update` after fixing the cause.
date -u +%Y-%m-%dT%H:%M:%SZ > "$MARKER"

if [[ ${#failures[@]} -gt 0 ]]; then
    echo "ndbash-deps: some steps failed (${failures[*]}). Fix and re-run: ndbash-update" >&2
    exit 1
fi
echo "ndbash-deps: done."
