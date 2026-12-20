# github-release-monitor

Self-hosted release watcher ([iamspido/github-release-monitor](https://github.com/iamspido/github-release-monitor))
that polls GitHub, GitLab, Codeberg and Forgejo repositories for new releases
and posts title + link notifications to Discord.

Watches **dozens of repos across multiple git hosts**, supports pre-release /
regex tag filtering and per-check digests (one message per polling round
instead of a flood).

## Architecture

```
github-release-monitor ──http──▶ apprise (sidecar) ──▶ Discord #releases
        │ 127.0.0.1:8000/notify        │ APPRISE_STATELESS_URLS=discord://…
        │                              │
        └── polls GitHub/GitLab/Codeberg/Forgejo APIs (outbound only)
```

- **LAN-only exposure**: `releases.drmarchent.com` via the `lan-gateway`
  listener `home-lan-github-release-monitor` — no Cloudflare parentRef.
- **Auth**: `AUTHENTICATION_METHOD=External` — the Gateway `ExternalAuth`
  filter forwards to Authelia (`*.drmarchent.com` access rules cover this
  host); the app's own auth gates are disabled.
- **State**: the watched-repo list lives in SQLite on the PVC (`/app/data`,
  UID 1001). This is UI-managed state — **export the repo list JSON from
  Settings → Data and commit it here as `repos.json`** so the declared list is
  in Git and can be re-imported after a restore.

## Secrets (Vault → ESO)

| Vault path | Keys | Consumed as |
|---|---|---|
| `kubernetes-homelab/github-release-monitor/config` | `better-auth-secret`, `auth-setup-token`, `github-token` | `BETTER_AUTH_SECRET`, `AUTH_SETUP_TOKEN`, `GITHUB_ACCESS_TOKEN` |
| `kubernetes-homelab/github-release-monitor/discord-webhook` | `url` (raw webhook URL) | `APPRISE_STATELESS_URLS` (ESO template converts to `discord://<id>/<token>`) |

The GitHub PAT needs **no scopes** (public repo access) — it raises the API
rate limit from 60 to 5000 requests/hour. Values are pushed by the
`terraform/02-vault-secrets` workspace (see `terraform/README.md`).

## Notes

- First run: open `https://releases.drmarchent.com`, add watched repos, set
  notifications to title + link and enable per-check digests in Settings.
- The apprise sidecar runs as root (upstream supervisord/nginx image) but is
  never exposed outside the pod; GRM itself runs as UID 1001.
- Image tags are tracked by Renovate (`kubernetes` manager).
