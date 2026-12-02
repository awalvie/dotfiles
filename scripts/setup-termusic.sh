#!/usr/bin/env bash
# termusic: resume where a track stopped (long talks), panels on the
# terminal's own background, and no emoji. termusic writes the rest of its config itself
# (volume, speed, keys, ...), so this only sets these keys, on a missing file
# or when they differ. No sudo.
#
# Usage: setup-termusic.sh
set -euo pipefail

dir=${XDG_CONFIG_HOME:-$HOME/.config}/termusic
conf=$dir/server.toml
tui=$dir/tui.toml

# The "Native" theme paints panels with the terminal's ANSI black, a lighter
# grey than its background; Reset keeps the terminal's own background.
# termusic writes tui.toml on its first start, so the next hms fixes it.
if [ -f "$tui" ] && grep -q '^background_color = "Background"' "$tui"; then
    echo ">>> termusic: panels on the terminal background"
    sed -i 's/^background_color = "Background"$/background_color = "Reset"/' "$tui"
fi

# No emoji: the library and playlist mark the selected line with 🦄 and 🚀,
# and the loop mode shows as an icon; the highlight bar and text do instead.
if [ -f "$tui" ] && grep -qE '^highlight_symbol = "[^"]+"|^use_loop_mode_symbol = true' "$tui"; then
    echo ">>> termusic: no emoji"
    sed -i -E 's/^highlight_symbol = ".*"$/highlight_symbol = ""/;
        s/^use_loop_mode_symbol = true$/use_loop_mode_symbol = false/' "$tui"
fi

if [ ! -f "$conf" ]; then
    echo ">>> termusic: writing $conf"
    mkdir -p "$(dirname "$conf")"
    printf '%s\n' 'version = "2"' '' '[player.remember_position]' \
        'music = "yes"' 'podcast = "yes"' >"$conf"
    exit 0
fi

# `music = ...` only appears under [player.remember_position]
if ! grep -qx 'music = "yes"' "$conf"; then
    echo ">>> termusic: remember the position in music"
    sed -i 's|^music = .*|music = "yes"|' "$conf"
fi
