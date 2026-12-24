# OpenTofu

Four independent OpenTofu workspaces:

| Workspace | Directory | Purpose |
|---|---|---|
| Longhorn crypto | `00-longhorn-crypto/` | Creates the `longhorn-crypto` LUKS Secret in `longhorn-system` (manual bootstrap) |
| Templates | `01-templates/` | Renders Kubernetes manifests from `.tftpl` files |
| Vault secrets | `02-vault-secrets/` | Generates secrets and pushes them to Vault (bootstrap) |
| Higress API keys | `03-higress-api-keys/` | Generates Higress `key-auth` keys, pushes to Vault, renders manifests |

Run commands through [`tf`](./tf) (or `task tf WS=<workspace> ARGS='<args>'`):

```bash
cd terraform/<workspace>
../tf init
../tf plan
../tf apply
```

The wrapper decrypts `terraform/secrets.env.age` in memory, exports `TF_VAR_*` entries (plus `B2_TFSTATE_*` as `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` for the S3 backend), and runs OpenTofu. For `00-longhorn-crypto` only, it also maps `BOOTSTRAP_LONGHORN_LUKS_KEY` to `TF_VAR_longhorn_luks_key`. It rejects legacy plaintext `*.auto.tfvars` files; each workspace's `encryption.tf` enforces state/plan encryption.

Templates only render Vault path references. Secret generation only writes to Vault. ESO pulls the resulting values into Kubernetes.

## Shared secrets

All inputs and bootstrap recovery values live in `terraform/secrets.env.age` (template: [`secrets.example.env`](./secrets.example.env)):

- `TF_VAR_*`: state encryption passphrase, Vault token, GitHub PATs, webhooks, OpenCode/OpenRouter keys.
- Non-`TF_VAR_*`: Longhorn LUKS key and Vault unseal keys. The wrapper does not export these generally; `BOOTSTRAP_LONGHORN_LUKS_KEY` is mapped only when running the `00-longhorn-crypto` workspace.

Setup:

```bash
openssl rand -hex 32                     # passphrase; store in password manager + offline backup
cp terraform/secrets.example.env terraform/secrets.env
chmod 600 terraform/secrets.env
$EDITOR terraform/secrets.env
age --passphrase --output terraform/secrets.env.age terraform/secrets.env
rm terraform/secrets.env
age --decrypt terraform/secrets.env.age >/dev/null
```

Edit and upload:

```bash
task secrets:edit
```

Or manually:

```bash
age --decrypt terraform/secrets.env.age > terraform/secrets.env
chmod 600 terraform/secrets.env
$EDITOR terraform/secrets.env
age --passphrase --output terraform/secrets.env.age.new terraform/secrets.env
mv terraform/secrets.env.age.new terraform/secrets.env.age
rm terraform/secrets.env
```

`secrets.env.age` and `secrets.env` are gitignored. Back up the encrypted file and passphrase separately. Never put the encrypted file in an OpenTofu auto-load path (`*.auto.tfvars*`).

OpenTofu has no native age support, so the small `tf` wrapper remains the decrypt-and-inject step.

### B2 secrets backup

`secrets.env.age` is uploaded as `bootstrap/secrets.env.age` in the private B2 bucket `h8s-tfstate` (keep bucket version history enabled).

```bash
task secrets:push   # upload current encrypted file
task secrets:pull   # fetch latest from B2 (fresh machine; prompts if B2_TFSTATE_* unset)
```

`push`/`edit` read `B2_TFSTATE_ACCESS_KEY_ID` / `B2_TFSTATE_SECRET_ACCESS_KEY` from `secrets.env.age`; `pull` reads them from the environment or prompts. Escrow the age passphrase, state encryption passphrase, and B2 application key separately from B2 and the machine.

## Remote state

All workspaces use the S3 backend against the private B2 bucket `h8s-tfstate` (`eu-central-003`), with state at `<workspace>/terraform.tfstate`. Shared backend settings live in [`backend.hcl`](./backend.hcl) and are passed by `tf` on `init`; each workspace's `backend.tf` only sets its key. The bucket needs version history and a bucket-scoped read/write/list key stored in `secrets.env.age` as `B2_TFSTATE_ACCESS_KEY_ID` / `B2_TFSTATE_SECRET_ACCESS_KEY`.

State remains encrypted by `encryption.tf`. B2 does not support S3 conditional writes, so `use_lockfile` cannot be used; run only one `plan`/`apply` at a time.

## State and plan encryption

Each workspace has an `encryption.tf` using OpenTofu AES-GCM state/plan encryption with PBKDF2 and `TF_VAR_state_encryption_passphrase` (`enforced = true`). Losing the passphrase makes the state unreadable; escrow it separately from the age passphrase. Do not rename the key provider or method once state is encrypted.

## Longhorn crypto workspace

Creates/updates the `longhorn-crypto` Secret in `longhorn-system` from `BOOTSTRAP_LONGHORN_LUKS_KEY` (escrowed separately; not stored in Vault).

```bash
cd terraform/00-longhorn-crypto
../tf init
../tf apply
```

Re-run with `../tf apply -replace=null_resource.longhorn_crypto` if the Secret is deleted manually.

## Templates workspace

```bash
cd terraform/01-templates
../tf init
../tf apply
```

Rendered files are written to their target directories and committed. Variables are in [`01-templates/variables.tf`](./01-templates/variables.tf):

| Variable | Default | Description |
|---|---|---|
| `kube_vip_ip` | `192.168.1.10` | LAN VIP for the cluster |
| `coredns_ip` | `192.168.1.11` | LAN IP for CoreDNS |
| `gateway_lan_ip` | `192.168.1.12` | LAN IP for ingress |
| `gateway_cloudflare_ip` | `20.0.0.0` | Fixed IP for the Cloudflare tunnel gateway |
| `kubernetes_domain` | `drmarchent.com` | Ingress domain |
| `s3_buckets` | `{ default = {}, mlflow = { max_size = "1Gi", import_key = true } }` | Garage S3 buckets |
| `opencode_go_api_token_count` | `1` | Must match `length(opencode_go_api_keys)` in `02-vault-secrets/` |

## Vault secrets workspace

Run after Vault is initialised and unsealed.

For Higress OpenCode Go, set `opencode_go_api_keys` to the ordered list of keys. They are written to `kubernetes-homelab/higress/opencode-go` as `api-token-1..N`; keep the count in sync with `opencode_go_api_token_count` in `01-templates/`.

For OpenRouter, set `openrouter_api_key`; written to `kubernetes-homelab/higress/openrouter`.

For Backblaze B2 backups, set `longhorn_b2_access_key_id` and `longhorn_b2_secret_access_key`; written to `kubernetes-homelab/longhorn/b2`. The Vault secrets workspace also creates the `vault-raft-snapshot` policy and `vault-snapshot` Kubernetes auth role used by the `vault-raft-backup` CronJob. Separately, set the B2 bucket name in `storage/longhorn/values.yaml` and `security/vault/resources/vault-backup-config.yaml` (currently `longhorn-pvc-backups`).

Variables are in [`02-vault-secrets/variables.tf`](./02-vault-secrets/variables.tf):

| Variable | Default | Description |
|---|---|---|
| `vault_namespace` | `vault` | Vault namespace |
| `vault_pod` | `vault-0` | Vault pod name |
| `vault_kv_mount` | `kubernetes-homelab` | Vault KV v2 mount |
| `vault_token_file` | `""` | Path to JSON with `.root_token` (fallback) |
| `authelia_docker_image` | `ghcr.io/authelia/authelia:latest` | Image for hash generation |
| `vault_token` | `""` | Vault token |
| `github_pat_token` | `""` | Renovate GitHub PAT |
| `discord_webhook_url` | `""` | Alertmanager Discord webhook |
| `model_watch_webhook_url` | `""` | model-watch Discord webhook |
| `github_release_monitor_github_token` | `""` | github-release-monitor GitHub PAT |
| `github_release_monitor_discord_webhook_url` | `""` | github-release-monitor Discord webhook |
| `opencode_go_api_keys` | `[]` | OpenCode Go API keys |
| `openrouter_api_key` | `""` | OpenRouter API key |
| `longhorn_b2_access_key_id` | `""` | B2 application key ID for Longhorn + Vault backups |
| `longhorn_b2_secret_access_key` | `""` | B2 application key secret for Longhorn + Vault backups |

### Outputs

```bash
../tf output -raw authelia_admin_password
../tf output -raw authelia_guest_password
../tf output -raw grafana_oidc_client_secret
../tf output -raw endurain_oidc_client_secret
../tf output -raw bytestash_oidc_client_secret
../tf output -raw argocd_oidc_client_secret
../tf output -raw openwebui_oidc_client_secret
../tf output -raw openwebui_secret_key
../tf output -raw cnpg_authelia_password
../tf output -raw endurain_fernet_key
../tf output -raw endurain_secret_key
../tf output -raw endurain_admin_password
../tf output -raw searxng_secret_key
../tf output -raw searxng_metrics_password
../tf output -raw grimmory_oidc_client_secret
../tf output -raw immich_oidc_client_secret
../tf output -raw karakeep_oidc_client_secret
```

Persist them after bootstrap if needed (the file is sensitive):

```bash
cd terraform/02-vault-secrets
../tf output -json > terraform.tfstate.outputs.json
chmod 600 terraform.tfstate.outputs.json
```

If state is gone but Vault still has the value:

```bash
kubectl exec -n vault vault-0 -- \
  vault kv get -format=json kubernetes-homelab/authelia/guest-password
```

### Recovering a missing Vault secret

`null_resource` provisioners only run on create/replace. Re-run the affected resource:

```bash
cd terraform/02-vault-secrets
../tf apply -replace=null_resource.vault_authelia_openwebui_oidc
```

The provisioners use `set -e`, so a failed `vault kv put` fails the apply.

`authelia/*-password` paths store only the argon2 hash. If state is lost, the plaintext is unrecoverable and the user must be reset (see `security/authelia/README.md`).

## Higress API keys workspace

Consumer names are committed in `variables.tf`. OpenTofu generates `sk-` + 128 random characters per consumer, pushes the key to Vault, and re-renders `networking/higress/resources/api-key-externalsecret.yaml` and `.../wasmplugins/key-auth.yaml`.

```bash
cd terraform/03-higress-api-keys
../tf init
../tf apply
```

Read keys with `../tf output -json api_keys`. Each key is stored at `kubernetes-homelab/higress/api-keys/<consumer>` (field `api-key`), synced into `higress-system/higress-api-keys`, and enforced by the `key-auth` WasmPlugin on `llm.drmarchent.com`.

## Vault secrets generated

| Vault path | Keys | Consumer |
|---|---|---|
| `kubernetes-homelab/authelia/encryption-key` | `encryption-key` | Authelia storage encryption |
| `kubernetes-homelab/authelia/session-secret` | `session-secret` | Authelia session |
| `kubernetes-homelab/authelia/hmac-secret` | `hmac-secret` | Authelia OIDC signing |
| `kubernetes-homelab/authelia/admin-password` | `hash` (argon2) | Authelia admin |
| `kubernetes-homelab/authelia/guest-password` | `hash` (argon2) | Authelia guest |
| `kubernetes-homelab/authelia/grafana-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + Grafana |
| `kubernetes-homelab/authelia/endurain-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + Endurain |
| `kubernetes-homelab/authelia/bytestash-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + ByteStash |
| `kubernetes-homelab/authelia/argocd-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + ArgoCD |
| `kubernetes-homelab/authelia/mlflow-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + MLflow |
| `kubernetes-homelab/authelia/openwebui-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + Open WebUI |
| `kubernetes-homelab/authelia/grimmory-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + Grimmory |
| `kubernetes-homelab/bytestash/jwt` | `secret`, `token-expiry` | ByteStash |
| `kubernetes-homelab/bytestash/oidc` | `client-secret-plaintext` | ByteStash |
| `kubernetes-homelab/searxng/searxng-secret` | `SECRET`, `METRICS_PASSWORD`, `METRICS_USERNAME` | SearXNG |
| `kubernetes-homelab/mlflow/oidc` | `secret-key` | MLflow |
| `kubernetes-homelab/openwebui/secret-key` | `secret-key` | Open WebUI |
| `kubernetes-homelab/garage/mlflow-garage-credentials` | `access-key-id`, `secret-access-key` | Garage + MLflow |
| `kubernetes-homelab/cnpg/authelia-user-credentials` | `username`, `password` | CNPG + Authelia |
| `kubernetes-homelab/cnpg/default-credentials` | `username`, `password` | CNPG default cluster |
| `kubernetes-homelab/cnpg/openwebui-user-credentials` | `username`, `password` | CNPG + Open WebUI |
| `kubernetes-homelab/cnpg/mlflow-user-credentials` | `username`, `password` | CNPG + MLflow |
| `kubernetes-homelab/cnpg/endurain-user-credentials` | `username`, `password` | CNPG + Endurain |
| `kubernetes-homelab/cnpg/harbor-user-credentials` | `username`, `password` | CNPG + Harbor |
| `kubernetes-homelab/cnpg/immich-user-credentials` | `username`, `password` | CNPG + Immich |
| `kubernetes-homelab/harbor/admin-credentials` | `HARBOR_ADMIN_USERNAME`, `HARBOR_ADMIN_PASSWORD` | Harbor admin |
| `kubernetes-homelab/garage/admin-token` | `admin-token` | Garage admin API |
| `kubernetes-homelab/grafana/admin-credentials` | `GF_SECURITY_ADMIN_USER`, `GF_SECURITY_ADMIN_PASSWORD` | Grafana admin |
| `kubernetes-homelab/endurain/fernet-key` | `fernet_key` | Endurain |
| `kubernetes-homelab/endurain/secret-key` | `secret_key` | Endurain |
| `kubernetes-homelab/endurain/admin-credentials` | `username`, `password` | Endurain |
| `kubernetes-homelab/renovate/github` | `token` | Renovate |
| `kubernetes-homelab/alertmanager/discord-webhook` | `url` | Alertmanager |
| `kubernetes-homelab/model-watch/webhook-url` | `url` | model-watch |
| `kubernetes-homelab/github-release-monitor/config` | `better-auth-secret`, `auth-setup-token`, `github-token` | github-release-monitor |
| `kubernetes-homelab/github-release-monitor/discord-webhook` | `url` | github-release-monitor |
| `kubernetes-homelab/higress/opencode-go` | `api-token-1..N` | Higress OpenCode Go |
| `kubernetes-homelab/higress/openrouter` | `api-key` | Higress OpenRouter |
| `kubernetes-homelab/higress/api-keys/karakeep` | `api-key` | Karakeep AI calls via Higress key-auth |
| `kubernetes-homelab/grimmory/oidc` | `client-secret-plaintext` | Grimmory |
| `kubernetes-homelab/grimmory/mariadb` | `root-password`, `user-password` | Grimmory MariaDB |
| `kubernetes-homelab/grimmory/admin-credentials` | `username`, `password` | Grimmory |
| `kubernetes-homelab/authelia/immich-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + Immich |
| `kubernetes-homelab/immich/oidc` | `client-secret-plaintext` | Immich |
| `kubernetes-homelab/authelia/karakeep-oidc` | `client-secret-hash`, `client-secret-plaintext` | Authelia + Karakeep |
| `kubernetes-homelab/karakeep/oidc` | `client-secret-plaintext` | Karakeep OIDC client |
| `kubernetes-homelab/karakeep/secrets` | `nextauth-secret`, `meili-master-key` | Karakeep app + Meilisearch |
| `kubernetes-homelab/harbor/internal-secrets` | `secret`, `CSRF_KEY`, `secretKey`, `JOBSERVICE_SECRET`, `REGISTRY_HTTP_SECRET`, `REGISTRY_PASSWD`, `REGISTRY_HTPASSWD`, `tls.key`, `tls.crt` | Harbor |
| `kubernetes-homelab/higress/api-keys/<consumer>` | `api-key` | Higress key-auth |
| `kubernetes-homelab/longhorn/b2` | `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_ENDPOINTS` | Longhorn B2 backup target + Vault Raft snapshot export |
