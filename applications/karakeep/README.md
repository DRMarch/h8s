# Karakeep

Self-hosted bookmark manager ([karakeep-app/karakeep](https://github.com/karakeep-app/karakeep)), served at `https://keep.drmarchent.com`.

## Deployment

ArgoCD multi-source app (`ci-cd/argo-cd/applications/bootstrap/karakeep.yaml`): Helm chart `karakeep` `0.36.0` with `applications/karakeep/helm/values.yaml`, plus PVCs/ExternalSecrets/Cilium policies from `applications/karakeep/resources/`.

Runs `karakeep` (web + workers, SQLite/assets in `/data`), `karakeep-chrome`, and `karakeep-meilisearch`. No PostgreSQL, object storage, Redis, or SMTP.

## Storage

`karakeep-data` (10Gi) and `karakeep-meilisearch` (2Gi) use `longhorn-encrypted` with `Delete=false`. Backups are disabled for now (no `encrypted-backup` labels); enable later by adding the two `recurring-job` labels to `karakeep-data`. Rebuild Meilisearch from Admin Settings → Background Jobs → Reindex All Bookmarks.

## Auth and AI

OIDC via Authelia (`karakeep`, PKCE S256, admins + 2FA); password auth disabled. Values ship with `DISABLE_SIGNUPS: "false"` for the first login; set it to `"true"` after the auto-promoted admin user exists.

AI uses Higress (`https://llm.drmarchent.com/v1`) with a dedicated `karakeep` key-auth consumer:

- Text/image tagging and LLM OCR: `go/deepseek-v4.1-flash` (`OCR_USE_LLM=true`).
- Embeddings: `go/qwen3-embedding-8b` (4096 dims).
- Set `OCR_USE_LLM=false` for local Tesseract, or switch `INFERENCE_IMAGE_MODEL` to `go/qwen3.8-flash` if OCR quality is poor.
- OCR applies to uploaded image assets; PDFs use embedded-text extraction.

Vault paths: `authelia/karakeep-oidc`, `karakeep/oidc`, `karakeep/secrets`, and `higress/api-keys/karakeep` (see `terraform/README.md`).

## Setup

1. `../tf apply` in `terraform/02-vault-secrets`, `terraform/01-templates`, then `terraform/03-higress-api-keys` (commit regenerated Higress manifests).
2. Sync ArgoCD; wait for the certificate `Ready`.
3. Log in via Authelia, verify admin, then set `DISABLE_SIGNUPS: "true"` and sync.

## Inspecting

```bash
kubectl -n argocd get application karakeep
kubectl -n karakeep get pods,pvc,externalsecrets,httproute
kubectl -n karakeep logs deploy/karakeep -c karakeep --tail=100
```
