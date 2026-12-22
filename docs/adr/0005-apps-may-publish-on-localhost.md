# Apps may also publish on 127.0.0.1

Supersedes the "Tailscale IP only" line of ADR 0004. An app that needs a secure context (install, offline use, OPFS) also publishes its port on `127.0.0.1`. Over the tailnet it is plain http, so those features work only on cachyos itself.

Why: browsers treat only https and localhost as secure, and we don't use `tailscale serve` for https.

## Consequences

- The tailnet address still works; data stored there is separate from the localhost copy (one origin each).
- `127.0.0.1` is not reachable from other hosts, so this exposes nothing new.
