#!/usr/bin/env bash
# The catalog links every app published in compose.yaml, and nothing else.
set -uo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
apps=$repo/config/apps

# Host ports on the Tailscale IP, minus the catalog's own port 80.
compose=$(grep -oE '"\$\{TS_IP\}:[0-9]+:' "$apps/compose.yaml" | grep -oE ':[0-9]+:' | tr -d : | grep -vx 80 | sort -u)
catalog=$(grep -oE 'data-port="[0-9]+"' "$apps/catalog/index.html" | grep -oE '[0-9]+' | sort -u)

fails=0
if [ -n "$compose" ] && [ "$compose" = "$catalog" ]; then echo "PASS: catalog matches compose ports"; else
    echo "FAIL: catalog does not match compose ports"
    diff <(echo "$compose") <(echo "$catalog") | sed 's/^</  compose only:/; s/^>/  catalog only:/' | grep only
    fails=1
fi
exit $fails
