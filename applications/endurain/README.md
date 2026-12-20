# Endurain

Self-hosted fitness tracker ([endurain-project/endurain](https://github.com/endurain-project/endurain)).
Served at `https://endurain.drmarchent.com` via the Cilium Gateway.

## Deployment

Deployed via ArgoCD (`ci-cd/argo-cd/applications/bootstrap/endurain.yaml`).
PostgreSQL is provided by CloudNative-PG
(`storage/cloudnative-pg/resources/clusters/endurain/`). Vault secrets are
provisioned by `terraform/02-vault-secrets/`.

## OIDC / Authelia SSO

| Component | Path | Role |
|---|---|---|
| Authelia OIDC client | `security/authelia/helm/values.yaml` (`identity_providers.oidc.clients[].client_id: 'endurain'`) | Issues ID tokens to Endurain |
| Vault secret | `authelia/endurain-oidc` (`client-secret-hash`, `client-secret-plaintext`) | Source of truth for the client secret |
| Authelia-side ESO secret | `security/authelia/helm/resources/endurain-client-secret-externalsecret.yaml` | Mounts the hash into Authelia |
| Endurain-side ESO secret | `applications/endurain/oidc-client-secret-externalsecret.yaml` | Provides the plaintext secret to the bootstrap job |
| Endurain admin credentials | `applications/endurain/admin-credentials-externalsecret.yaml` | Pulls `endurain/admin-credentials` from Vault |
| SSO bootstrap job | `applications/endurain/bootstrap-sso-job.yaml` | PostSync hook that creates/updates the IdP and enables SSO |

The callback URL is
`https://endurain.drmarchent.com/api/v1/public/idp/callback/authelia`; the
`authelia` path segment is the IdP slug.

On every sync, `endurain-bootstrap-sso` waits for Endurain, logs in with the
Vault-managed admin credentials (falling back to the fresh-install
`admin`/`admin` credentials and rotating the password), creates or updates the
`authelia` IdP row, and enables SSO. To re-run it without another change,
sync the ArgoCD Application or delete the finished Job.

### Operational notes

- **Rotating the client secret**: update both keys under
  `kubernetes-homelab/authelia/endurain-oidc` in Vault, restart Authelia, and
  re-run the bootstrap job so Endurain receives the new plaintext.
- **Default admin credentials**: a fresh database starts with `admin`/`admin`;
  the bootstrap job rotates this to the Vault-managed password.
- **Access control**: the `*.drmarchent.com` rules in
  `security/authelia/helm/values.yaml` cover Endurain; admins require 2FA and
  guests use one-factor auth. The OIDC client only allows the `admins` group.
- **Common SSO issues**:
  - `Invalid redirect URI` — the IdP slug must produce the callback URL above.
  - Duplicate account — the Endurain user's email must match the email Authelia
    returns; update it in **Settings → Profile** before linking.
  - SSO button missing — confirm the IdP row is enabled and that the user is
    signed out.

## Strava integration

Endurain syncs activities and gear from Strava per user. Each user supplies
their own Strava API client ID and secret; tokens are stored encrypted in the
Endurain database.

- In Strava at https://www.strava.com/settings/api, set **Website** to
  `https://endurain.drmarchent.com` and **Authorization Callback Domain** to
  `endurain.drmarchent.com` (just the host).
- In Endurain under **Settings → Integrations**, paste the Client ID and Client
  Secret and link Strava.
- `ENDURAIN_HOST` in `deployment.yaml` must be the HTTPS base URL **without a
  trailing slash**; changing it requires a pod restart.
- Unlinking removes the tokens and deletes previously imported Strava
  activities and gear, per Strava's API terms.

If Strava returns `redirect_uri: invalid`, check the Callback Domain and that
`ENDURAIN_HOST` uses the same host, scheme `https`, and no trailing slash; see
[Strava auth docs](https://developers.strava.com/docs/authentication/).

## Source files

| File | Role |
|---|---|
| `deployment.yaml` | Endurain Deployment |
| `service.yaml` | ClusterIP `endurain:8080` |
| `pvc.yaml` | 10Gi Longhorn volume for data and logs |
| `secret-key-externalsecret.yaml` | ESO ExternalSecret for `SECRET_KEY` |
| `fernet-key-externalsecret.yaml` | ESO ExternalSecret for `FERNET_KEY` |
| `oidc-client-secret-externalsecret.yaml` | ESO ExternalSecret for the OIDC client plaintext |
| `admin-credentials-externalsecret.yaml` | ESO ExternalSecret for the Endurain admin password |
| `bootstrap-sso-job.yaml` | PostSync Job configuring the OIDC provider |
| `kustomization.yaml` | Bundles the resources above |
