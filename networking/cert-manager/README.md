# cert-manager

cert-manager issues workload TLS certificates from Vault's PKI secrets engine.

## Deployment

Managed by ArgoCD:

- `cert-manager-helm` (`ci-cd/argo-cd/applications/bootstrap/cert-manager-helm.yaml`) installs chart `cert-manager` `v1.22.0` in namespace `cert-manager` using `networking/cert-manager/helm/values.yaml` (CRDs, Gateway API support, ServiceMonitor, ACME solver DNS pointing at CoreDNS LAN).
- `cert-manager-resources` (`ci-cd/argo-cd/applications/bootstrap/cert-manager-resources.yaml`) applies `networking/cert-manager/resources`.

## Vault PKI

Vault's `pki` engine is the cluster root CA; setup commands are in `security/vault/README.md`. Resources include:

- `vault-issuer-service-account.yaml` / `vault-issuer-service-account-secret.yaml`: cert-manager ServiceAccount and token Secret for Vault Kubernetes auth.
- `vault-issuer.yaml`: `ClusterIssuer` `vault-issuer` using `pki/sign/drmarchent-dot-com`.
- `selfsigned-issuer.yaml`: `selfsigned-issuer` `ClusterIssuer` for bootstrap use.
- `certificates/`: per-app `Certificate` manifests issuing `<app>-homelab-local-tls` in workload namespaces, plus `wildcard-drmarchent-local.yaml` for the `cloudflare-gateway` listener.

Certificates are rendered by OpenTofu (`terraform/01-templates`) from `terraform/01-templates/templates/networking/cert-manager/resources/certificates/*.tftpl`; edit the templates rather than rendered YAML. Clients must trust the root CA (`cluster-root-ca.pem`; see `SETUP.md`).
