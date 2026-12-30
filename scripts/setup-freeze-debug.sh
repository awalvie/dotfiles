#!/usr/bin/env bash
# Record why this PC freezes: lockup detectors that panic, crash logs saved
# through EFI pstore, and a 1 GB journal. Idempotent: sudo only when
# something has to change. The kernel options take effect after a reboot.
#
# Usage: setup-freeze-debug.sh <system/freeze-debug dir>
set -euo pipefail

SRC="${1:?missing system/freeze-debug dir}"
LIMINE=/etc/default/limine
OPTS="nmi_watchdog=panic softlockup_panic=1 panic=30 efi_pstore.pstore_disable=0"
OPTS+=" softlockup_all_cpu_backtrace=1 hardlockup_all_cpu_backtrace=1"

if [ -f "$LIMINE" ] && ! grep -q "efi_pstore.pstore_disable=0" "$LIMINE"; then
    echo ">>> freeze-debug: lockup panics and pstore on the kernel command line (sudo required)"
    sudo cp "$LIMINE" "$LIMINE.bak"
    sudo sed -i "s/quiet nowatchdog splash/quiet splash $OPTS/" "$LIMINE"
    if ! grep -q "efi_pstore.pstore_disable=0" "$LIMINE"; then
        echo "freeze-debug: 'quiet nowatchdog splash' not found in $LIMINE" >&2
        exit 1
    fi
    # Restore on failure, so the next run edits and rebuilds again.
    sudo limine-update || { sudo cp "$LIMINE.bak" "$LIMINE"; exit 1; }
fi

journald=0
for f in sysctl.d/99-freeze-debug.conf systemd/journald.conf.d/00-journal-size.conf; do
    if ! cmp -s "$SRC/${f##*/}" "/etc/$f"; then
        echo ">>> freeze-debug: installing /etc/$f (sudo required)"
        sudo install -Dm644 "$SRC/${f##*/}" "/etc/$f"
        if [[ $f == systemd/* ]]; then journald=1; fi
    fi
done

# Service steps need a booted systemd (not the container test).
[ -d /run/systemd/system ] || exit 0

if [ "$(cat /proc/sys/kernel/nmi_watchdog)" != 1 ]; then
    echo ">>> freeze-debug: turning on the hard-lockup detector (sudo required)"
    sudo sysctl -q -p /etc/sysctl.d/99-freeze-debug.conf
fi
if [ "$journald" = 1 ]; then
    sudo systemctl restart systemd-journald
fi
if ! systemctl is-enabled --quiet systemd-pstore; then
    echo ">>> freeze-debug: enabling systemd-pstore (sudo required)"
    sudo systemctl enable systemd-pstore
fi
