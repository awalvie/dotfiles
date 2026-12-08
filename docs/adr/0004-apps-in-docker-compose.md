# Apps run in Docker Compose, built from their flakes

On cachyos, each app runs as a service in `config/apps/compose.yaml`. One shared `Dockerfile` builds the app's flake (`packages.default`) and copies it into a busybox image. Ports are published on the Tailscale IP only. We are not tailnet admins, so no `tailscale serve` or HTTPS.

Deploy is `docker compose up -d --build --wait <app>`. No rollback command: revert and deploy again.

Why: experiments stay off the host, and `docker compose down -v <app>` removes one fully. Docker was already installed. No custom tools.

## Considered Options

- **Nix profiles and our own `deploy` script.** Pollutes the host; a custom tool to maintain.
- **deploy-rs.** Deploys over SSH, even locally; rollback checks only SSH.
- **Apps as flake inputs.** Each deploy changes `flake.lock`.
- **Dokku, Coolify, Kamal.** Too much for one Compose file.
- **Podman Quadlet.** One more package.

## Consequences

- An app's flake builds `packages.default`, binary in `bin/`.
- No Claude Code or host tools in the container.
- Docker can start before Tailscale at boot, so `scripts/setup-apps.sh` sets `net.ipv4.ip_nonlocal_bind=1`.
- The catalog page is edited by hand.
