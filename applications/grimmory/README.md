# Grimmory

Self-hosted ebook/PDF library ([grimmory-tools/grimmory](https://github.com/grimmory-tools/grimmory)). Served at `https://read.drmarchent.com`.

## Deployment

ArgoCD multi-source app (`ci-cd/argo-cd/applications/bootstrap/grimmory.yaml`): the Helm chart bundled in the app repo at `deploy/helm/grimmory` (revision `v3.7.0`), local values from `applications/grimmory/helm/values.yaml`, and PVCs/ExternalSecrets/network policies from `applications/grimmory/resources/`. Vault secrets are provisioned by `terraform/02-vault-secrets/`.

Storage uses encrypted Longhorn (`longhorn-encrypted`) volumes: `grimmory-books` (10Gi), `grimmory-data` (1Gi), `grimmory-bookdrop` (1Gi), and the bundled MariaDB PVC (512Mi, via `mariadb.persistence` in `helm/values.yaml`). All carry the Longhorn `encrypted-backup` labels and are backed up daily to B2. The library PVCs use `argocd.argoproj.io/sync-options: Delete=false`.

The MariaDB holds annotations, reading progress, and OIDC config; restore both the MariaDB and books/data volumes via [Longhorn restore](../../storage/longhorn/README.md#restore-a-backup).

## Initial setup

1. `../tf apply` in `terraform/02-vault-secrets/`, then let ArgoCD sync.
2. The `grimmory-bootstrap-oidc` PostSync job provisions the admin user (Vault: `grimmory/admin-credentials`), configures, tests and enables OIDC automatically.
3. Only manual step: create the first library rooted at `/books` — **Book Per File** suits papers (organization mode is permanent per library).

Local admin backdoor: `/login?local=true` (or set `FORCE_DISABLE_OIDC=true` in the Helm values if locked out).

## Notes

- OIDC: confidential client, PKCE S256, restricted to `admins` with 2FA. Authelia has no back-channel logout, so that endpoint is unused.
- The chart has no `strategy: Recreate` knob; an image upgrade can stall if the new pod lands off the RWO node — `kubectl -n grimmory delete pod -l app.kubernetes.io/name=grimmory` unsticks it.

## Inspecting

```bash
kubectl -n argocd get application grimmory
kubectl -n grimmory get pods,pvc,externalsecrets,httproute
kubectl -n longhorn-system get recurringjobs.longhorn.io
```
