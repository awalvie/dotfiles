#!/usr/bin/env bash
# Let Docker bind the Tailscale IP before Tailscale is up (ADR 0004).
set -euo pipefail

conf=/etc/sysctl.d/50-apps.conf
line="net.ipv4.ip_nonlocal_bind=1"
if [ "$(cat "$conf" 2>/dev/null)" != "$line" ]; then
    echo ">>> apps: set ip_nonlocal_bind (sudo)"
    echo "$line" | sudo tee "$conf" >/dev/null
    sudo sysctl -q -p "$conf"
fi
