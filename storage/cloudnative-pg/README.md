# CloudNative-PG

[CloudNative-PG (CNPG)](https://cloudnative-pg.io/) manages the cluster's
PostgreSQL databases (Authelia, Open WebUI, MLflow, Endurain, Harbor, and a
default cluster).

## How it fits in

Each consumer gets a directory under `resources/clusters/<name>/` containing a
`Cluster`, an application `Database`, a `PodMonitor`, and its credentials
Secret. App-role passwords are generated in-cluster by `kubernetes-secret-generator`
(annotated `Secret` manifests) except Authelia, whose credentials are managed
by ESO from Vault (`kubernetes-homelab/cnpg/authelia-user-credentials`).

## Resources

- `operator/values.yaml`: CNPG operator Helm values.
- `resources/clusters/<name>/`: one `Cluster` manifest per consumer.

## Deployment

- `cloudnative-pg-helm.yaml`: installs the operator.
- `cloudnative-pg-resources.yaml`: applies all cluster manifests.

## Adding a Postgres database

1. Copy an existing directory under `resources/clusters/` (for example
   `openwebui/`).
2. Update the `Cluster`, `Database`, `PodMonitor`, and credential Secret names
   and namespace; add the generated password annotation to the Secret.
3. Add the directory to `resources/clusters/kustomization.yaml`.
4. Point the workload at the `cnpg-<name>-rw.<namespace>.svc.cluster.local`
   host and credential Secret.
