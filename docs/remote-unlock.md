# Remote unlock

cachyos only (ADR 0007). At boot the initramfs joins the personal tailnet as
`meidua-initrd`. Set up by `scripts/setup-remote-unlock.sh`.

```bash
ssh -t root@meidua-initrd unlock   # the keyboard prompt still works
```

## One-time setup

The script waits until this is done.

1. AUR: `mkinitcpio-systemd-extras`, `mkinitcpio-tailscale`.
2. Tailnet policy (meru): `tag:initrd` in `tagOwners`, never an ACL `src`; an
   SSH rule for root on `tag:initrd`.
3. `sudo setup-initcpio-tailscale --advertise-tags=tag:initrd`
4. `hms`, then test once at the desk.

Rebuild images with `limine-update`, not `mkinitcpio -P`.
