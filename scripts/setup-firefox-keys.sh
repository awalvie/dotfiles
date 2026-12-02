#!/usr/bin/env bash
# Add our Firefox shortcuts (about:keyboard) to the default profile's
# customKeys.json. Firefox rewrites that file when you change a shortcut, so
# merge instead of link: keys set in about:keyboard stay, ours win. Firefox
# reads the file at start, so restart it after a change. Does nothing when
# the file already has our keys.
#
# Usage: setup-firefox-keys.sh <customKeys.json>
set -euo pipefail

SRC="${1:?missing customKeys.json}"

for base in "$HOME/.config/mozilla/firefox" "$HOME/.mozilla/firefox"; do
    ini="$base/installs.ini"
    [ -f "$ini" ] || continue
    sed -n 's/^Default=//p' "$ini" | sort -u | while read -r profile; do
        dst="$base/$profile/customKeys.json"
        [ -d "$base/$profile" ] || continue
        old=$(cat "$dst" 2>/dev/null || echo '{}')
        new=$(jq -s '.[0] * .[1]' <(echo "$old") "$SRC")
        if [ "$(jq -S . <<<"$old")" != "$(jq -S . <<<"$new")" ]; then
            echo ">>> firefox: shortcuts in $dst (restart Firefox)"
            printf '%s\n' "$new" > "$dst"
        fi
    done
done
