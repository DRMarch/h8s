# Hashicorp Vault

## Helm

Vault is deployed by the `vault-helm` ArgoCD Application (sync-wave `-400`, chart `hashicorp/vault` `0.35.0`, values in `security/vault/helm/values.yaml`).

### Deployment Manual (bootstrap/reference only)

```bash
helm repo add hashicorp https://helm.releases.hashicorp.com

helm install vault hashicorp/vault \
  --version 0.35.0 \
  --namespace vault \
  --create-namespace \
  --values helm/values.yaml
```

## Storage backend

Vault uses **integrated storage (Raft)** on the `data-vault-0` PVC, configured through
`server.ha.enabled: true` with `replicas: 1`. The chart adds `vault-active`,
`vault-standby`, and the `vault-discovery-role` RBAC needed by Kubernetes service
registration; existing clients keep using the `vault` and `vault-internal` Services.

With one replica this is not yet highly available, but it enables Raft snapshots for
offsite backups:

```bash
kubectl -n vault exec vault-0 -- vault operator raft snapshot save /tmp/vault.snapshot
```

Vault is sealed after every restart. Unseal with three of the five Shamir keys:

```bash
kubectl -n vault exec vault-0 -- vault operator unseal
```

## Resources

`security/vault/resources/` is managed by the `vault-resources` ArgoCD Application (sync-wave `-399`).

### Deployment Manual (bootstrap/reference only)

```bash
kubectl apply -k security/vault/resources
```

The resources include the `vault-raft-backup` CronJob, `vault-snapshot` ServiceAccount, `vault-backup-config` ConfigMap, `vault-backup-b2` ExternalSecret, and `vault-sa-tokenreview-binding` ClusterRoleBinding for Kubernetes auth token reviews. The B2 bucket name and public `age` recipient are in `vault-backup-config.yaml`.

## First Time Installation

If installing for the first time, you will need to [initialise the vault](https://developer.hashicorp.com/vault/docs/commands/operator/init). Run:

```bash
kubectl exec -ti vault-0 -n vault -- vault operator init
```

***BE SURE TO SAVE THE OUTPUT SOMEWHERE SAFE!***

You will then need to unseal the server:

```bash
kubectl exec -ti vault-0 -n vault -- vault operator unseal
```

### Kubernetes Service Accounts

In order for ESO to use a service account to access Vault, run the following:

```bash
kubectl exec -ti vault-0 -n vault -- /bin/sh
vault login
vault auth enable kubernetes
vault secrets enable -path=kubernetes-homelab kv-v2
vault write auth/kubernetes/config \
    kubernetes_host=https://$KUBERNETES_SERVICE_HOST:$KUBERNETES_SERVICE_PORT \
    kubernetes_ca_cert=@/var/run/secrets/kubernetes.io/serviceaccount/ca.crt 

vault policy write external-secrets-reader - <<EOF
path "kubernetes-homelab/data/*" {
  capabilities = ["create", "read", "update", "delete", "patch"]
}
path "kubernetes-homelab/metadata/*" {
  capabilities = ["create", "read", "update", "list", "delete"]
}
EOF

vault write auth/kubernetes/role/external-secrets-vault-auth \
    bound_service_account_names=external-secrets-vault-auth \
    bound_service_account_namespaces=external-secrets \
    policies=external-secrets-reader \
    ttl=24h
```

### Cert Manager Root CA Service

Vault is setup to be the root CA service for [cert-manager](../../networking/cert-manager/README.md). Run the following (assuming you have run the above):

```bash
kubectl exec -ti vault-0 -n vault -- /bin/sh

DOMAIN="drmarchent.com"
ROLE_NAME=$(echo $DOMAIN | sed 's/\./\-dot\-/')
echo "Vault role name: $ROLE_NAME"

# Enable PKI secrets engine
vault secrets enable pki

# Increase TTL from 30 days -> 1 year
vault secrets tune -max-lease-ttl=8760h pki

# Create self-signed root CA 
vault write pki/root/generate/internal \
    common_name=$DOMAIN \
    ttl=8760h

# Update the CRL location and issuing certificates
vault write pki/config/urls \
    issuing_certificates="http://127.0.0.1:8200/v1/pki/ca" \
    crl_distribution_points="http://127.0.0.1:8200/v1/pki/crl"

# Configure a role that maps a name in Vault to a procedure for generating a certificate
vault write pki/roles/$ROLE_NAME \
    allowed_domains=$DOMAIN \
    allow_bare_domains=true \
    allow_subdomains=true \
    max_ttl=72h

# Create a policy to enable read access to the PKI secrets engine paths
vault policy write pki - <<EOF
path "pki*"                   { capabilities = ["read", "list"] }
path "pki/sign/$ROLE_NAME"    { capabilities = ["create", "update"] }
path "pki/issue/$ROLE_NAME"   { capabilities = ["create"] }
EOF

# Create role for a K8s service account to use
vault write auth/kubernetes/role/vault-issuer \
    bound_service_account_names=vault-issuer \
    bound_service_account_namespaces=cert-manager \
    policies=pki \
    ttl=20m
```

Read more here:
- https://developer.hashicorp.com/vault/docs/secrets/pki/setup
- https://developer.hashicorp.com/vault/tutorials/archive/kubernetes-cert-manager



### Vault Secrets

This cluster uses Vault to store secret API keys to avoid exposing them in manifests. The following API keys will need to be setup

First login to the vault

```bash
kubectl exec -ti vault-0 -n vault -- /bin/sh

vault login

```

Follow the next subsections for the expected API keys

#### GitHub App

##### Argo Events
Argo Events uses a GitHub App private key to authenticate with the repository and trigger workflows from repository events.

```bash
export ARGO_EVENTS_GITHUB_APP_PRIVATE_KEY="<INSERT_YOUR_GITHUB_APP_PRIVATE_KEY_HERE>"
vault kv put kubernetes-homelab/argo-events/github-app private-key="$ARGO_EVENTS_GITHUB_APP_PRIVATE_KEY"
```

##### Renovate

The Renovate GitHub PAT is managed by OpenTofu (`terraform/02-vault-secrets/`).

**1. Create a GitHub fine-grained PAT** (https://github.com/settings/personal-access-tokens → "Generate new token" → "Fine-grained token"):

- **Token name**: e.g. `renovate-h8s`
- **Resource owner**: your account
- **Expiration**: pick one (rotate before it expires)
- **Repository access**: "Only select repositories" → select `DRMarch/h8s`
- **Permissions → Repository permissions** (all others: "No access"):
  - **Contents**: Read and write
  - **Pull requests**: Read and write
  - **Metadata**: Read-only (auto-set, but verify)

> ⚠️ A read-only PAT will let Renovate authenticate but fail when pushing, with:
> `remote: Permission to DRMarch/h8s.git denied to DRMarch. ... 403`
> The PAT MUST have Contents: Write and Pull requests: Write.

**2. Add the PAT and Vault token to the age-encrypted secrets file**:

```bash
# Edit the plaintext working copy, then re-encrypt it
age --decrypt terraform/secrets.env.age > terraform/secrets.env
chmod 600 terraform/secrets.env
$EDITOR terraform/secrets.env           # fill in TF_VAR_vault_token and TF_VAR_github_pat_token
age --passphrase --output terraform/secrets.env.age.new terraform/secrets.env
mv terraform/secrets.env.age.new terraform/secrets.env.age
rm terraform/secrets.env
```

**3. Run OpenTofu**:

```bash
cd terraform/02-vault-secrets
../tf init
../tf apply
```

OpenTofu pushes the PAT to `kubernetes-homelab/renovate/github` (key `token`).
The renovate-operator picks it up via the ExternalSecret at
`ci-cd/renovate/resources/github-token-secret.yaml`.

#### Cloudflared Tunnel

Cloudflared tunnel creates a secure, encrypted connection from Cloudflare's edge to your cluster, allowing you to expose services without opening firewall ports.

```bash
export CLOUDFLARE_TUNNEL_TOKEN="<INSERT_YOUR_CLOUDFLARE_TUNNEL_TOKEN_HERE>"
vault kv put kubernetes-homelab/cloudflare/tunnel private-key="$CLOUDFLARE_TUNNEL_TOKEN"
```

### Raft Backups

The `vault-raft-backup` CronJob runs daily at 03:30 UTC and keeps the last 30 age-encrypted snapshots under `vault/raft/` in the Backblaze B2 bucket.

- It logs in to Vault using Kubernetes auth (`vault-snapshot` ServiceAccount in namespace `vault`, projected token audience `vault`).
- `terraform/02-vault-secrets` creates the least-privilege `vault-raft-snapshot` Vault policy (`read` on `sys/storage/raft/snapshot`) and the `auth/kubernetes/role/vault-snapshot` role. The B2 key is written to `kubernetes-homelab/longhorn/b2` and synced into the `vault-backup-b2` Secret.
- Snapshots are encrypted with `age` before upload. The public recipient is in `resources/vault-backup-config.yaml`; the matching private key must be kept in the password manager plus an offline copy. Without it, snapshot files cannot be decrypted.
- Longhorn also backs up the `data-vault-0` volume. The age-encrypted Raft snapshot is an independent fallback/protection against block-backup corruption.

### Restore from Raft Backup

Use this when the Vault block backup is unavailable or a Vault-native snapshot point is preferred. Treat the age private key and Vault unseal keys as required recovery material.

1. Pause Vault's Argo reconciliation and run the same Vault version on fresh encrypted storage.
2. Download the chosen snapshot from B2 (`vault/raft/<timestamp>.snap.age`) and decrypt it locally with the escrowed age private key:

   ```bash
   age --decrypt -i <age-private-key-file> -o vault.snapshot vault-<timestamp>.snap.age
   ```

3. Copy the decrypted snapshot into the running Vault pod, initialise/unseal and authenticate an empty Vault with temporary credentials, then restore:

   ```bash
   vault operator raft snapshot restore -force /tmp/vault.snapshot
   ```

4. Restart the Vault pod and unseal it with 3 of the 5 original Shamir unseal keys.
5. Authenticate with the original credentials and verify a known secret, the PKI root CA, and ESO secret sync. Resume Argo and remove temporary files and credentials.
6. On a rebuilt cluster, update Vault's Kubernetes auth configuration with the new API server and CA.

### Pod Rescheduling

Whenever the pod(s) for Vault are rescheduled, they will need to be [unsealed](https://developer.hashicorp.com/vault/docs/concepts/seal) again. Run:

```bash
kubectl exec -ti vault-0 -n vault -- vault operator unseal
```

Enter in 3 of the keys produced from the [first time installation](#first-time-installation).

