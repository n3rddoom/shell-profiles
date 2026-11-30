#!/usr/bin/env bash
# Re-render the fastfetch logos in this folder from src/*.png.
#
# The logos are pre-rendered (committed .ansi files) so hosts need no chafa,
# no ImageMagick, and no terminal pixel-size query at runtime - fastfetch just
# prints them as a raw logo. Run this only when adding or changing a logo.
#
# Needs chafa >= 1.14 (apt install chafa), or run it in a container:
#   docker run --rm -v "$PWD:/w" -w /w debian:trixie \
#     bash -c 'apt-get update -qq && apt-get install -y -qq chafa >/dev/null && bash render.sh'
#
# Settings were picked by rasterizing variants at real terminal cell size:
# - Two colours per cell (foreground + background). Foreground-only rendering
#   can't draw a white/orange edge inside one cell and came out blurry.
# - BG: the terminal background. Edge cells are blended against it, so on a
#   very different theme the logo's outline picks up a faint halo; re-render
#   with your background if that bothers you. Fully transparent cells are
#   left unpainted either way.
# - FONT_RATIO: cell width / height of the terminal font (FiraCode Nerd Font
#   in Windows Terminal measures ~0.40). chafa's default 0.5 stretched the
#   logos vertically.
# - No dithering, max quality.
# Keep SIZE in sync with --logo-width/--logo-height in
# bash-profile/configs/ndbash-config.sh.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

SIZE="${SIZE:-32x14}"
BG="${BG:-1e1e1e}"
FONT_RATIO="${FONT_RATIO:-0.4}"

for src in src/*.png; do
    name=$(basename "$src" .png)
    chafa --format symbols --symbols block --colors full \
        --bg "$BG" --font-ratio "$FONT_RATIO" --dither none --work 9 \
        --size "$SIZE" --animate off --polite on "$src" > "$name.ansi"
    echo "rendered $name.ansi ($(wc -l < "$name.ansi") lines)"
done
