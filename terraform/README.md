# OpenTofu

Three independent OpenTofu workspaces:

| Workspace | Directory | Purpose |
|---|---|---|
| Templates | `01-templates/` | Renders Kubernetes manifests from `.tftpl` files |
| Vault secrets | `02-vault-secrets/` | Generates secrets and pushes them to Vault (bootstrap) |
| Higress API keys | `03-higress-api-keys/` | Generates Higress `key-auth` keys, pushes to Vault, renders manifests |

Run commands through [`tf`](./tf):

```bash
cd terraform/<workspace>
../tf init
../tf plan
../tf apply
```

The wrapper decrypts `terraform/secrets.env.age` in memory, exports only `TF_VAR_*` entries, and runs OpenTofu. It also enables state/plan encryption and rejects legacy plaintext `*.auto.tfvars` files.

Templates only render Vault path references. Secret generation only writes to Vault. ESO pulls the resulting values into Kubernetes.

## Shared secrets

All inputs and bootstrap recovery values live in `terraform/secrets.env.age` (template: [`secrets.example.env`](./secrets.example.env)):

- `TF_VAR_*`: state encryption passphrase, Vault token, GitHub PATs, webhooks, OpenCode/OpenRouter keys.
- Non-`TF_VAR_*`: Longhorn LUKS key and Vault unseal keys. The wrapper does not export these to OpenTofu.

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

Edit later:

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

## State and plan encryption

Each workspace has an `encryption.tf` using OpenTofu AES-GCM state/plan encryption with PBKDF2 and `TF_VAR_state_encryption_passphrase` (`enforced = true`). Losing the passphrase makes the state unreadable; escrow it separately from the age passphrase. Do not rename the key provider or method once state is encrypted.

## Templates workspace

```bash
cd terraform/01-templates
../tf init
../tf apply
```

Rendered files are written to their target directories and committed. Variables are in [`templates/variables.tf`](./templates/variables.tf):

| Variable | Default | Description |
|---|---|---|
| `kube_vip_ip` | `192.168.1.10` | LAN VIP for the cluster |
| `coredns_ip` | `192.168.1.11` | LAN IP for CoreDNS |
| `gateway_lan_ip` | `192.168.1.12` | LAN IP for ingress |
| `kubernetes_domain` | `drmarchent.com` | Ingress domain |
| `s3_buckets` | `{ default = {}, mlflow = { max_size = "1Gi", import_key = true } }` | Garage S3 buckets |
| `opencode_go_api_token_count` | `1` | Must match `length(opencode_go_api_keys)` in `02-vault-secrets/` |

## Vault secrets workspace

Run after Vault is initialised and unsealed.

For Higress OpenCode Go, set `opencode_go_api_keys` to the ordered list of keys. They are written to `kubernetes-homelab/higress/opencode-go` as `api-token-1..N`; keep the count in sync with `opencode_go_api_token_count` in `01-templates/`.

For OpenRouter, set `openrouter_api_key`; written to `kubernetes-homelab/higress/openrouter`.

Variables are in [`vault-secrets/variables.tf`](./vault-secrets/variables.tf):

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

### Outputs

```bash
../tf output -raw authelia_admin_password
../tf output -raw authelia_guest_password
../tf output -raw grafana_oidc_client_secret
../tf output -raw endurain_oidc_client_secret
../tf output -raw openwebui_oidc_client_secret
../tf output -raw openwebui_secret_key
../tf output -raw cnpg_authelia_password
../tf output -raw endurain_fernet_key
../tf output -raw endurain_secret_key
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

The provisioners read back the written path so failed writes fail the apply.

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
| `kubernetes-homelab/cnpg/authelia-user-credentials` | `username`, `password` | CNPG + Authelia |
| `kubernetes-homelab/endurain/fernet-key` | `fernet_key` | Endurain |
| `kubernetes-homelab/endurain/secret-key` | `secret_key` | Endurain |
| `kubernetes-homelab/renovate/github` | `token` | Renovate |
| `kubernetes-homelab/model-watch/webhook-url` | `url` | model-watch |
| `kubernetes-homelab/github-release-monitor/config` | `better-auth-secret`, `auth-setup-token`, `github-token` | github-release-monitor |
| `kubernetes-homelab/github-release-monitor/discord-webhook` | `url` | github-release-monitor |
| `kubernetes-homelab/higress/opencode-go` | `api-token-1..N` | Higress OpenCode Go |
| `kubernetes-homelab/higress/openrouter` | `api-key` | Higress OpenRouter |
