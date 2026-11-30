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
# Settings were picked by comparing variants side by side: foreground-only
# block symbols (no background colours, so it works on any terminal theme),
# max quality, perceptual colour matching, and a 0.6 alpha threshold to drop
# faint anti-aliased edge pixels. Keep SIZE in sync with NDBASH_LOGO_SIZE in
# bash-profile/configs/ndbash-config.sh.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

SIZE="30x15"

for src in src/*.png; do
    name=$(basename "$src" .png)
    chafa --format symbols --fg-only --symbols block --colors full \
        --size "$SIZE" --work 9 --color-space din99d --threshold 0.6 \
        --animate off --polite on "$src" > "$name.ansi"
    echo "rendered $name.ansi ($(wc -l < "$name.ansi") lines)"
done
