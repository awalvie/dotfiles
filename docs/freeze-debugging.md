# Freeze debugging

cachyos only, temporary (ADR 0007). Set up by `scripts/setup-freeze-debug.sh`.

After a freeze, the crash log is in `/var/lib/systemd/pstore` (deleted after 14 days).

Test it once, with work saved:

```bash
sync; echo c | sudo tee /proc/sysrq-trigger
```

No log after a real freeze points to hardware: first turn EXPO off in the BIOS.

## Revert

Drop `setupFreezeDebug` from `nix/hosts/cachyos.nix`, delete this file and the
script, then:

```bash
sudo sed -i 's/quiet splash nmi_watchdog=panic softlockup_panic=1 panic=30 efi_pstore.pstore_disable=0 softlockup_all_cpu_backtrace=1 hardlockup_all_cpu_backtrace=1/quiet nowatchdog splash/' /etc/default/limine
sudo limine-update
sudo rm /etc/sysctl.d/99-freeze-debug.conf /etc/systemd/journald.conf.d/00-journal-size.conf
sudo systemctl disable systemd-pstore
```
