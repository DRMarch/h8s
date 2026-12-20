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

## Restore a database

CNPG PGDATA volumes are backed up as encrypted Longhorn volumes. Restore is crash-consistent to the backup point; WAL already inside PGDATA is replayed on startup.

1. Pause `cloudnative-pg-resources` and the affected application's Argo sync.
2. Create or sync the `Cluster` with `cnpg.io/reconciliationLoop: disabled` in its annotations.
3. Restore the Longhorn volume and create its PV/PVC in the original namespace with the original claim name, following [Longhorn restore](../longhorn/README.md#restore-a-backup). Wait for the PVC to be **Bound**.
4. Patch the restored PVC metadata before enabling CNPG:
   - labels `cnpg.io/cluster`, `cnpg.io/instanceName`, `cnpg.io/pvcRole: PG_DATA`, `cnpg.io/instanceRole: primary`, `role: primary`
   - annotations `cnpg.io/nodeSerial` (for example `"1"`) and `cnpg.io/pvcStatus: ready`
   - replace old `ownerReferences` with a controller reference to the new `Cluster` UID
5. Set the restored instance as primary, then enable reconciliation:

   ```bash
   kubectl -n NAMESPACE patch cluster CLUSTER --subresource=status --type=merge \
     -p '{"status":{"targetPrimary":"INSTANCE"}}'
   kubectl -n NAMESPACE annotate cluster CLUSTER cnpg.io/reconciliationLoop-
   ```

6. Wait for the Cluster to become Ready, verify the application data, then resume Argo sync.

The additional metadata/reconciliation steps above are required for a recreated CNPG `Cluster` to adopt a restored PGDATA PVC; verify them in the first restore drill.
