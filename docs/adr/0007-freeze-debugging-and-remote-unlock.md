# Freeze debugging and remote unlock

meidua locks up fully and leaves no trace. Two changes:

- **Lockups panic.** `nowatchdog` is gone; `nmi_watchdog=panic softlockup_panic=1 panic=30` reboot the PC after a lockup, and EFI pstore keeps the kernel log of the crash. CachyOS turns the NMI watchdog off by sysctl, so we turn it back on.
- **Remote unlock.** The initramfs joins the personal tailnet as `meidua-initrd` (`mkinitcpio-tailscale`, `sd-network`), so the disk can be unlocked over SSH after that reboot.

## Considered Options

- **TPM unlock.** No password at boot, but without Secure Boot the TPM protects almost nothing.
- **SSH in the initramfs, LAN only.** No tailnet key on `/boot`, but no unlock from away.
- **A network KVM.** Works even when the boot network fails, but is extra hardware.

## Consequences

- Two AUR packages, installed by hand: the first host packages outside pacman (ADR 0001).
- The initrd node key is plain text on the unencrypted `/boot`. Tagged `tag:initrd` with no ACL `src`, a stolen key reaches nothing. Revoke it in the admin console.
- A lockup reboots the PC; until remote unlock works it then waits at the password prompt.
- Images are rebuilt with `limine-update`; the package's `mkinitcpio -P` hook finds no presets here.
