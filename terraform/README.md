# Terraform

This directory contains two **separate** Terraform workspaces with distinct lifecycles:

| Workspace | Directory | Purpose | Run |
|---|---|---|---|
| **Templates** | `templates/` | Renders K8s manifests from `.tftpl` files (ExternalSecrets, HTTPRoutes, certificates) | Every config change |
| **Secrets** | `vault-secrets/` | Generates random secrets, hashes (argon2, pbkdf2), pushes to Vault | Once at cluster bootstrap |
| **Higress API Keys** | `higress-api-keys/` | Generates Higress `key-auth` consumer keys, pushes them to Vault, and renders the ExternalSecret + WasmPlugin manifests | When adding/rotating Higress API keys |

## Why separate?

Templates **never** contain secret values — they only reference Vault paths. Secrets provisioning **never** renders K8s manifests — it only pushes values to Vault. The contract between them is the Vault path schema.

```
vault-secrets/main.tf               ← generates random_password, hashes, vault kv put
       │
       ▼
    Vault
authelia/encryption-key
authelia/session-secret
authelia/hmac-secret
authelia/admin-password
authelia/guest-password
authelia/grafana-oidc
authelia/endurain-oidc
cnpg/authelia-user-credentials
endurain/fernet-key
endurain/secret-key
renovate/github                    (token — GitHub fine-grained PAT)
       │
       │  ESO ExternalSecret pulls
       ▼
templates/templates/*.tftpl         ← renders ExternalSecret YAMLs (no variable substitution)
       │
       │  ArgoCD applies
       ▼
K8s Secrets → ESO mounts → Authelia / Grafana / Endurain / Renovate read
```

## Templates workspace (`templates/`)

Renders ExternalSecrets, HTTPRoutes, certificates, and other K8s resources. Run whenever you change a template or variable.

```bash
cd terraform/templates
terraform init
terraform apply
```

Rendered files land in their target directories (committed to git).

### Variables

Edit [`templates/variables.tf`](./templates/variables.tf):

| Variable | Default | Description |
|---|---|---|
| `kube_vip_ip` | `192.168.1.10` | LAN fixed IP for the cluster |
| `coredns_ip` | `192.168.1.11` | LAN fixed IP for CoreDNS |
| `gateway_lan_ip` | `192.168.1.12` | LAN IP for ingress traffic |
| `kubernetes_domain` | `drmarchent.com` | Domain for ingress |
| `s3_buckets` | `{ default = {}, mlflow = { max_size = "1Gi", import_key = true } }` | Garage S3 buckets (quota size, optional key import from Vault) |
| `opencode_go_api_token_count` | `1` | Number of OpenCode Go `api-token-N` entries to render into the Higress ExternalSecret + ai-proxy WasmPlugins (must match `length(opencode_go_api_keys)` in `vault-secrets/`) |

## Secrets workspace (`vault-secrets/`)

Run once after Vault is initialised and unsealed.

### Quick start (recommended)

The recommended workflow is to put all bring-your-own secrets in a single
`secrets.auto.tfvars` file, which Terraform loads automatically — no `-var`
flags needed:

```bash
cd terraform/vault-secrets
cp secrets.example.tfvars secrets.auto.tfvars
$EDITOR secrets.auto.tfvars      # fill in vault_token, github_app_id, etc.

terraform init
terraform apply
```

`secrets.auto.tfvars` is gitignored — never commit real values.

For the Higress OpenCode Go provider, set `opencode_go_api_keys` to a list of bring-your-own keys. Terraform writes them to `kubernetes-homelab/higress/opencode-go` as `api-token-1..N`; the Higress ExternalSecret then materializes them in `higress-system`. Keep the entry count in sync with `opencode_go_api_token_count` in the templates workspace. Leave the list empty to skip this optional provider resource.

For the Higress OpenRouter provider, set `openrouter_api_key`. Terraform writes it to `kubernetes-homelab/higress/openrouter`; the Higress ExternalSecret then materializes it in `higress-system`. Leave it empty to skip this optional
provider resource.

### Legacy: passing variables on the CLI

You can still pass variables on the command line (backward compatible):

```bash
cd terraform/vault-secrets
terraform init
terraform apply \
  -var='vault_token_file=/path/to/vault-init.json' \
  -var='github_pat_token=github_pat_xxxxxxxxxxxxx'
```

Save the sensitive outputs:

```bash
terraform output -json > terraform.tfstate.outputs.json
```

### Variables

Edit [`vault-secrets/variables.tf`](./vault-secrets/variables.tf):

| Variable | Default | Description |
|---|---|---|
| `vault_namespace` | `vault` | K8s namespace where Vault runs |
| `vault_pod` | `vault-0` | Vault pod name |
| `vault_kv_mount` | `kubernetes-homelab` | Vault KV v2 mount path |
| `vault_token_file` | `""` | Path to JSON file with `.root_token` key (fallback if `vault_token` not set) |
| `authelia_docker_image` | `ghcr.io/authelia/authelia:latest` | Image for crypto hash generation |
| `vault_token` | `""` | Vault root token (preferred over `vault_token_file`) |
| `github_pat_token` | `""` | GitHub fine-grained PAT for Renovate |
| `discord_webhook_url` | `""` | Discord webhook URL for Alertmanager cluster alerts |
| `model_watch_webhook_url` | `""` | Discord webhook URL for model-watch model change notifications |
| `opencode_go_api_keys` | `[]` | Ordered OpenCode Go API keys for Higress token failover (written as `api-token-1..N`) |
| `openrouter_api_key` | `""` | OpenRouter API key for the Higress provider bridge |

### Outputs (sensitive)

All values that are recoverable in plaintext live as Terraform outputs. The user-facing login passwords are `authelia_admin_password` and `authelia_guest_password`; the rest are application-to-application credentials (OIDC client secrets, DB passwords, app encryption keys) you typically only need for debugging or rotation.

```bash
# Standard users (hand these out to humans)
terraform output -raw authelia_admin_password     # Admin login at https://auth.drmarchent.com
terraform output -raw authelia_guest_password     # Guest login (forward-auth only, no OIDC)

# OIDC client secrets (between Authelia and the relying party)
terraform output -raw grafana_oidc_client_secret   # Grafana -> Authelia token exchange
terraform output -raw endurain_oidc_client_secret  # Endurain -> Authelia token exchange
terraform output -raw openwebui_oidc_client_secret # Open WebUI -> Authelia token exchange
terraform output -raw openwebui_secret_key         # Open WebUI WEBUI_SECRET_KEY (JWT signing)

# Database + app secrets (rarely needed; keep safe)
terraform output -raw cnpg_authelia_password       # Postgres role `authelia`
terraform output -raw endurain_fernet_key          # Endurain Fernet key
terraform output -raw endurain_secret_key          # Endurain session secret
```

**Persisting for later:** Terraform does not retain sensitive outputs across `terraform apply` runs once the state is read. To preserve them after the initial bootstrap:

```bash
terraform output -json > terraform.tfstate.outputs.json
chmod 600 terraform.tfstate.outputs.json
```

Then retrieve later with:

```bash
terraform output -raw authelia_guest_password      # works as long as state is intact
# OR, if the state is gone but Vault still has the value:
kubectl exec -n vault vault-0 -- \
  vault kv get -format=json kubernetes-homelab/authelia/guest-password
```

### Recovering a missing Vault secret

`null_resource` provisioners only run on create/replace, so `terraform apply` alone
will **not** re-push a secret whose Vault path was lost (e.g. after a Vault restore).
Symptoms: the consuming `ExternalSecret` reports `Secret does not exist`. Fix:

```bash
cd terraform/vault-secrets
# Re-run the provisioner(s) for the affected secret(s), e.g.:
terraform apply -replace=null_resource.vault_authelia_openwebui_oidc
terraform apply -replace=null_resource.vault_openwebui_secret_key
```

The provisioners now also read back the written path (`vault kv get`) so a failed
write fails the apply instead of silently recording success.

> **Note:** for the `authelia/*-password` paths, Vault only stores the **argon2 hash**, not the plaintext. Once the Terraform state is lost, the plaintext is unrecoverable and the user must be reset (see "Rotation" in `security/authelia/README.md`).

## Higress API keys workspace (`higress-api-keys/`)

Dedicated workspace for the Higress `key-auth` plugin keys. Consumer **names** are committed in `variables.tf` (`higress_external_api_consumers` / `higress_internal_api_consumers`, not secret); Terraform generates an sk- prefixed key per consumer (sk- + 128 random chars, like the Authelia passwords), pushes it to Vault, and **re-renders** the two consuming manifests (`networking/higress/resources/api-key-externalsecret.yaml` and `.../wasmplugins/key-auth.yaml`) — no manifest hand-editing is needed.

```bash
cd terraform/higress-api-keys
cp secrets.example.tfvars secrets.auto.tfvars
$EDITOR secrets.auto.tfvars      # vault_token only
terraform init
terraform apply
```

Each consumer lands in Vault at `kubernetes-homelab/higress/api-keys/<consumer>` (field `api-key`), is synced by ESO into the `higress-system/higress-api-keys` Secret, and is enforced by the `key-auth` WasmPlugin on `llm.drmarchent.com`. Read generated keys with `terraform output -json api_keys`. The rendered manifests contain no secret values — only Vault/secret references. See the workspace README for adding and removing consumers (edit `variables.tf`).

### Secrets generated

| Vault path | Keys | Consumer |
|---|---|---|
| `kubernetes-homelab/authelia/encryption-key` | `encryption-key` | Authelia storage encryption |
| `kubernetes-homelab/authelia/session-secret` | `session-secret` | Authelia session + identity validation |
| `kubernetes-homelab/authelia/hmac-secret` | `hmac-secret` | Authelia OIDC token signing |
| `kubernetes-homelab/authelia/admin-password` | `hash` (argon2) | Authelia init container — `admin` user |
| `kubernetes-homelab/authelia/guest-password` | `hash` (argon2) | Authelia init container — `guest` user (restricted) |
| `kubernetes-homelab/authelia/grafana-oidc` | `client-secret-hash` (pbkdf2), `client-secret-plaintext` | Authelia (hash) + Grafana (plaintext) |
| `kubernetes-homelab/authelia/endurain-oidc` | `client-secret-hash` (pbkdf2), `client-secret-plaintext` | Authelia (hash) + Endurain (plaintext) |
| `kubernetes-homelab/cnpg/authelia-user-credentials` | `username`, `password` | CNPG + Authelia Postgres auth |
| `kubernetes-homelab/endurain/fernet-key` | `fernet_key` | Endurain Fernet crypto |
| `kubernetes-homelab/endurain/secret-key` | `secret_key` | Endurain session signing |
| `kubernetes-homelab/renovate/github` | `token` | Renovate GitHub fine-grained PAT |
| `kubernetes-homelab/model-watch/webhook-url` | `url` | model-watch Discord webhook (model add/remove alerts) |
| `kubernetes-homelab/github-release-monitor/config` | `better-auth-secret`, `auth-setup-token`, `github-token` | github-release-monitor auth + GitHub API access |
| `kubernetes-homelab/github-release-monitor/discord-webhook` | `url` | github-release-monitor Discord webhook (release alerts), converted to `discord://` by ESO |
| `kubernetes-homelab/higress/opencode-go` | `api-token-1..N` | Higress OpenCode Go provider tokens |
| `kubernetes-homelab/higress/openrouter` | `api-key` | Higress OpenRouter provider key |
