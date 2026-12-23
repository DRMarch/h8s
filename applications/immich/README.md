# Immich

Self-hosted photo and video library ([immich-app/immich](https://github.com/immich-app/immich)), served at `https://photos.drmarchent.com`.

## Deployment

ArgoCD Application `immich` (sync-wave `5`, namespace `immich`) is a multi-source app:

- Helm chart `oci://ghcr.io/immich-app/immich-charts/immich` (`0.14.0`) with `applications/immich/helm/values.yaml` (app image `v4.0.0`).
- `applications/immich/resources/` for PVCs, the OIDC ExternalSecret, and the KEDA ScaledObject.

## Architecture

- **Auth**: Authelia OIDC, restricted to `admins` with 2FA; local login and initial setup are disabled.
- **PostgreSQL**: CNPG cluster `cnpg-immich` in `storage/cloudnative-pg/resources/clusters/immich/` (PostgreSQL 19 with `vchord`, 16Gi on `longhorn-encrypted`).
- **Storage**: `immich-library` (64Gi) and disposable `immich-server-cache` (1Gi) PVCs on `longhorn-encrypted`.
- **Autoscaling**: `immich-machine-learning` is scaled 1–4 by KEDA `ScaledObject` `immich-machine-learning` based on Immich queue metrics.
- **Ingress**: `networking/gateway/resources/http-routes/immich.yaml` and certificate `networking/cert-manager/resources/certificates/immich-homelab-local.yaml`.

## Secrets (Vault → ESO)

| Vault path | Consumer |
|---|---|
| `kubernetes-homelab/authelia/immich-oidc` | Authelia client hash (`security/authelia/helm/resources/immich-client-secret-externalsecret.yaml`) |
| `kubernetes-homelab/immich/oidc` | `applications/immich/resources/immich-oidc-externalsecret.yaml` |
| `kubernetes-homelab/cnpg/immich-user-credentials` | CNPG role and server DB credentials |

Provisioned by `terraform/02-vault-secrets/`.

## Backups

`immich-library` and the `cnpg-immich` PGDATA volume carry the `encrypted-backup` labels and are backed up daily to B2. `immich-server-cache` is disposable and not backed up. Restore with the [Longhorn restore procedure](../../storage/longhorn/README.md#restore-a-backup) and, for PGDATA, the [CNPG restore steps](../../storage/cloudnative-pg/README.md#restore-a-database).

## Inspecting

```bash
kubectl -n argocd get application immich
kubectl -n immich get pods,pvc,externalsecrets
kubectl -n immich get scaledobject immich-machine-learning
```
