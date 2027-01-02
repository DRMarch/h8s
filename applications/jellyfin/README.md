# Jellyfin

Media server ([jellyfin/jellyfin](https://github.com/jellyfin/jellyfin)), served at `https://media.drmarchent.com`.

## Deployment

ArgoCD Application `jellyfin` (sync-wave `5`, namespace `jellyfin`) uses:

- Chart `jellyfin` from `https://jellyfin.github.io/jellyfin-helm`.
- Values in `applications/jellyfin/helm/values.yaml`.
- Resources in `applications/jellyfin/resources/`.
- Route and certificate in `networking/`.

## Storage

All persistent volumes use the `longhorn-encrypted` storage class (`ReadWriteOnce`):

- `jellyfin-config` (10Gi) — mounted at `/config`.
- `jellyfin-cache` (5Gi) — mounted at `/cache`.
- `jellyfin-recordings` (32Gi) — mounted at `/config/data/livetv/recordings`; Live TV recordings are stored here.
