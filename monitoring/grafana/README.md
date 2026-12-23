# Grafana

Cluster dashboards and observability UI, served at `https://grafana.drmarchent.com` via the Cilium Gateway.

## Deployment

Managed by ArgoCD in namespace `monitoring`:

- `grafana-operator-helm` (`ci-cd/argo-cd/applications/bootstrap/grafana-operator-helm.yaml`) installs chart `grafana-operator` `5.26.0` with `monitoring/grafana/values.yaml`.
- `grafana-operator-resources` (`ci-cd/argo-cd/applications/bootstrap/grafana-operator-resources.yaml`) applies `monitoring/grafana/resources`.

## Resources

- `resources/grafana.yaml`: `Grafana` CR (`grafana.drmarchent.com`), Authelia OIDC (`admins` → Admin, others → Viewer), 5Gi PVC on `longhorn-encrypted`.
- `resources/admin-credentials.yaml`: ExternalSecret for `kubernetes-homelab/grafana/admin-credentials` (`GF_SECURITY_ADMIN_USER`, `GF_SECURITY_ADMIN_PASSWORD`), written by `terraform/02-vault-secrets/credentials.tf`.
- `resources/oidc-client-secret-externalsecret.yaml`: ExternalSecret for `kubernetes-homelab/authelia/grafana-oidc` (`client-secret-plaintext`), generated from `terraform/01-templates`.
- `resources/datasources/prometheus.yaml`: default Prometheus datasource.
- `resources/dashboards/`: dashboard definitions per source, patched by `instanceSelector` to the `Grafana` CR.
- `networking/gateway/resources/http-routes/grafana.yaml`: Gateway route.

## Inspecting

```bash
kubectl -n argocd get applications grafana-operator-helm grafana-operator-resources
kubectl -n monitoring get pods,grafana,grafanadatasources,grafanadashboards
kubectl -n monitoring get externalsecrets
```
