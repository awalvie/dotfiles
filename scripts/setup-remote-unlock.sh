#!/usr/bin/env bash
# Unlock the LUKS disk over Tailscale at boot: the initramfs joins the tailnet
# as <host>-initrd, then `ssh -t root@<host>-initrd unlock`. Idempotent: sudo
# only when something has to change.
#
# One-time manual steps (the script waits until they are done):
#   AUR: mkinitcpio-systemd-extras, mkinitcpio-tailscale
#   sudo setup-initcpio-tailscale --advertise-tags=tag:initrd   (secret: not in git)
#
# Usage: setup-remote-unlock.sh <system/remote-unlock dir>
set -euo pipefail

SRC="${1:?missing system/remote-unlock dir}"
STATE_DIR=/etc/initcpio/tailscale
DROPIN=/etc/mkinitcpio.conf.d/50-remote-unlock.conf

# The tailscale hook fails the image build without both files.
ready() {
    pacman -Q mkinitcpio-systemd-extras mkinitcpio-tailscale >/dev/null 2>&1 || return 1
    if [ -x "$STATE_DIR" ]; then
        [ -s "$STATE_DIR/tailscaled.state" ] && [ -s "$STATE_DIR/default.env" ]
    elif cmp -s "$SRC/50-remote-unlock.conf" "$DROPIN"; then
        return 0 # root-only dir; trust the earlier run instead of asking for sudo
    else
        sudo test -s "$STATE_DIR/tailscaled.state" && sudo test -s "$STATE_DIR/default.env"
    fi
}

if ! ready; then
    # A drop-in left without its hooks breaks every later kernel install.
    if [ -e "$DROPIN" ]; then
        echo ">>> remote-unlock: hooks or node state missing; removing $DROPIN (sudo required)"
        sudo rm "$DROPIN"
        sudo limine-update
    fi
    echo ">>> remote-unlock: skipped; see the one-time steps in $0"
    exit 0
fi

changed=0
install_file() {
    if ! cmp -s "$1" "$2"; then
        echo ">>> remote-unlock: installing $2 (sudo required)"
        sudo install -Dm644 "$1" "$2"
        changed=1
    fi
}
install_file "$SRC/20-wired.network" /etc/systemd/network-initramfs/20-wired.network
install_file "$SRC/95-initramfs-tailscale.hook" /etc/pacman.d/hooks/95-initramfs-tailscale.hook
install_file "$SRC/50-remote-unlock.conf" "$DROPIN"

if [ "$changed" = 1 ]; then
    echo ">>> remote-unlock: rebuilding initramfs and limine entries (sudo required)"
    # Remove the drop-in on failure, so the next run installs and rebuilds again.
    sudo limine-update || { sudo rm -f "$DROPIN"; sudo limine-update; exit 1; }
fi
