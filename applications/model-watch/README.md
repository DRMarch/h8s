# model-watch

Polls the cluster's OpenAI-compatible `/v1/models` endpoint via Higress every 5 minutes and sends a Discord webhook when models are added or removed (upstream: [DRMarch/model-watch](https://github.com/DRMarch/model-watch)).

## Deployment

ArgoCD Application `model-watch` syncs Kustomize path `applications/model-watch` into namespace `model-watch`.

- `cronjob.yaml`: `CronJob` every 5 minutes (`concurrencyPolicy: Forbid`), image `ghcr.io/drmarch/model-watch:f819fd0`, calling `http://higress-internal.higress-system.svc.cluster.local` and notifying Discord.
- `model-watch-externalsecret.yaml`: `OPENAI_API_KEY` from `kubernetes-homelab/higress/api-keys/model-watch` (provisioned by `terraform/03-higress-api-keys`); `WEBHOOK_URL` from `kubernetes-homelab/model-watch/webhook-url` (provisioned by `terraform/02-vault-secrets`).
- `pvc.yaml`: 32Mi `model-watch-data` on `longhorn-encrypted` stores the last-seen model baseline. It has no backup labels; a rebuild starts with a fresh baseline.

## Inspecting

```bash
kubectl -n argocd get application model-watch
kubectl -n model-watch get cronjob,jobs,pvc,externalsecret
kubectl -n model-watch logs job/<latest-job-name> --tail=100
```

Trigger a test run:

```bash
kubectl -n model-watch create job --from=cronjob/model-watch model-watch-test
```
