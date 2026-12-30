# dotfiles

Nix flake + home-manager. Hosts: `cachyos`, `darwin` (see `nix/hosts/`).

- `config/` → `~/.config`
- `home/` → `~`
- `system/` → copied with sudo by `scripts/`

## Install

```bash
git clone <repo> ~/dotfiles && ~/dotfiles/bootstrap.sh
```

First run takes 10–20 min.

## Use

```bash
hms                      # apply (in a real terminal, it may need sudo)
nix flake update && hms  # update, then commit flake.lock
nr <pkg>                 # run a program from nixpkgs
ns <pkg>                 # shell with a program from nixpkgs
theme set <name>
```

`git add` new files before `hms`.

## Packages

- CLI tools: nix
- GPU apps and system services: pacman
- Desktop apps on cachyos: Flatpak, listed in `nix/hosts/cachyos.nix`

Removing a Flatpak from the list doesn't uninstall it. Run
`flatpak uninstall --user <id>` too.

1Password on cachyos: AUR, by hand (`makepkg -si`), for `1password` and
`1password-cli`. SSO unlock in `op` needs the setgid `/usr/bin/op` and the
non-Flatpak app.

## Themes

Themes live in `config/themes/`. To add one, add its folder, its Noctalia
palette link and its nvim plugin, then run `tests/theme.sh`.

## Firefox

Vimium C settings are in `config/mozilla/firefox/vimium-c.json`. Import them
from the Vimium C options page.

## Tests

`tests/cachyos.sh` tests the last commit, so commit before you run it.

## Apps

cachyos only. Apps run in Docker on every address: whichever tailnet is up
(`http://meidua-2/` on work, `http://meidua/` on personal), the LAN and localhost.

```bash
docker compose up -d --build --wait <app>   # deploy, from any folder
docker compose logs -f <app>
docker compose down <app>
```

Apps that need `claude` use a host service, e.g. `loppis-claude-helper`.

New app: a flake with `packages.default`, a service in
`config/apps/compose.yaml`, a row in `config/apps/catalog/index.html`.
`tests/apps.sh` (run on commit) checks the two list the same ports.

## Freezes and remote unlock

cachyos only. After a freeze, the crash log is in `/var/lib/systemd/pstore`
(deleted after 14 days).
Test it once, with work saved: `sync; echo c | sudo tee /proc/sysrq-trigger`.

Temporary. To revert once the freezes are solved, drop `setupFreezeDebug`
from `cachyos.nix`, then:

```bash
sudo sed -i 's/quiet splash nmi_watchdog=panic softlockup_panic=1 panic=30 efi_pstore.pstore_disable=0 softlockup_all_cpu_backtrace=1 hardlockup_all_cpu_backtrace=1/quiet nowatchdog splash/' /etc/default/limine
sudo limine-update
sudo rm /etc/sysctl.d/99-freeze-debug.conf /etc/systemd/journald.conf.d/00-journal-size.conf
sudo systemctl disable systemd-pstore
```

Remote unlock, one-time setup (`scripts/setup-remote-unlock.sh` waits for it):

```bash
# AUR: mkinitcpio-systemd-extras, mkinitcpio-tailscale
sudo setup-initcpio-tailscale --advertise-tags=tag:initrd   # personal tailnet
hms
```

Tailnet policy: `tag:initrd` in `tagOwners`, never an ACL `src`. Unlock with
`ssh -t root@meidua-initrd unlock`; the keyboard prompt still works. Rebuild
images with `limine-update`, not `mkinitcpio -P`.
