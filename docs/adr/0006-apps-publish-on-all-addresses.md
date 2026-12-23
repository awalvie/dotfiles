# Apps publish on all addresses

Supersedes ADR 0005 and, in ADR 0004, "Tailscale IP only" and the `ip_nonlocal_bind` consequence. Apps publish their ports on `0.0.0.0`.

Why: meidua switches between the work and personal tailnets, and each gives it a different IP. One fixed IP breaks the apps on the other tailnet.

## Considered Options

- **Both tailnet IPs.** Works, but each tailnet IP lives in config.
- **A second Tailscale in a container.** On both tailnets at once, but one more login and container.

## Consequences

- The apps are open on the LAN too, with no login. Docker's ports bypass ufw.
- No `.env`, no `TS_IP`, no `setup-apps.sh`.
- Localhost counts as a secure context, so apps that need one work there.
