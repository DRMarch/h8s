# Longhorn

[Longhorn](https://longhorn.io/) is the cluster's distributed block storage. It turns the local disks on each TRIGKEY N100 into replicated, persistent volumes for StatefulSets (Postgres, MinIO/Garage, etc.).

## Prerequisites

Each node must have the Longhorn dependencies installed. See [SETUP.md](../../SETUP.md#8-additional-setup) for the `open-iscsi`, `nfs-common`, `cryptsetup`, and `dmsetup` install steps, and the `multipathd` disable step.

## How it fits in

Longhorn provisions `PersistentVolumeClaim`s consumed by stateful workloads. The default StorageClass `longhorn-encrypted` encrypts every volume with LUKS using the `longhorn-crypto` Secret, uses 2 replicas, and retains PVs on delete.

Backups are opt-in per PVC through two labels:

- `recurring-job.longhorn.io/source: enabled`
- `recurring-job-group.longhorn.io/encrypted-backup: enabled`

The 16 backup-scope volumes carry those labels. Other volumes are still encrypted at rest but stay outside the `encrypted-backup` group.

## Resources

- `values.yaml`: Longhorn Helm chart values (B2 backup target, replica count, default StorageClass settings).
- `resources/storageclass-encrypted.yaml`: default encrypted StorageClass.
- `resources/longhorn-b2-externalsecret.yaml`: syncs the B2 application key from Vault (`kubernetes-homelab/longhorn/b2`) into the `longhorn-b2` Secret.
- `resources/recurring-job-backup.yaml`: daily `encrypted-backup` job (03:00 UTC, 30-day age-based retention, concurrency 2).
- `resources/networkpolicy-allow-monitoring.yaml`: `NetworkPolicy` allowing Prometheus to scrape Longhorn's metrics endpoints.

`longhorn-crypto` is created separately by `terraform/00-longhorn-crypto` from the escrowed `BOOTSTRAP_LONGHORN_LUKS_KEY`; it must never be regenerated or replaced with a different passphrase while backups exist.

## Backups

### Backblaze B2 setup

1. Create a private B2 bucket in the `eu-central-003` region.
2. Set the bucket lifecycle to **Keep only the last version of the file** without expiry on active objects. Longhorn owns backup retention.
3. Create a bucket-scoped Application Key with read/write/list permissions.
4. Add the key ID and secret to `terraform/secrets.env.age` as `TF_VAR_longhorn_b2_access_key_id` and `TF_VAR_longhorn_b2_secret_access_key`, then run:

   ```bash
   cd terraform/02-vault-secrets
   ../tf apply
   ```

   This writes `kubernetes-homelab/longhorn/b2` in Vault.
5. Confirm the bucket name in `values.yaml` and `security/vault/resources/vault-backup-config.yaml` matches (`longhorn-pvc-backups`).
6. Commit and push, then verify:

   ```bash
   kubectl -n longhorn-system get backuptarget default
   kubectl -n longhorn-system get recurringjobs.longhorn.io
   kubectl -n longhorn-system get backups.longhorn.io
   ```

`daily-backup` runs at 03:00 UTC with age-based retention `720h` (30 days). All backups of encrypted volumes are encrypted with the volume LUKS key.

## Restore a Backup

This is the manual restore procedure used for a full cluster rebuild or a single-volume loss.

### Full cluster rebuild

1. Rebuild the base cluster per [SETUP.md](../../SETUP.md), install Cilium and ArgoCD, and deploy the platform pieces (Longhorn, CNPG operator, Vault, ESO) **without allowing stateful workload Applications to sync yet**. Otherwise their PVCs will be created empty before restore.
2. Recreate `longhorn-crypto` from escrow (for example `terraform/00-longhorn-crypto` with the original `BOOTSTRAP_LONGHORN_LUKS_KEY`).
3. Create `longhorn-b2` from the escrowed B2 key until Vault/ESO is available. The bucket target is configured by `values.yaml`; wait for `BackupTarget/default` to become available and for `backupvolumes.longhorn.io` / `backups.longhorn.io` to sync from B2.
4. Choose the backup point for each of the 16 backup-scope volumes. Normally use the latest Completed backup; for corruption, choose the newest backup before the bad point within the 30-day window.
5. For each volume, restore it in the Longhorn UI:

   ```bash
   kubectl -n longhorn-system port-forward svc/longhorn-frontend 8080:80
   ```

   Open **Backup and Restore → Backups**, select the **Completed** backup and click **Restore**:
   - keep the pre-filled volume name (or use the original volume name)
   - `v1`
   - `ReadWriteOnce`
   - **Number of Replicas** `2`
   - tick **Encrypted**
   - wait for the restored volume to finish and become healthy

6. Open the restored volume and choose **Create PV/PVC**:

   | Field | Value |
   |---|---|
   | PV Name | keep the pre-filled name |
   | Secret Namespace | `longhorn-system` |
   | Secret Name | `longhorn-crypto` |
   | Storage Class Name | `longhorn-encrypted` |
   | File System | `Ext4` |
   | Create PVC / Use Previous PVC | leave both ticked |
   | PVC Name / Namespace | verify they match the application's original claim |

   Longhorn prefills the original PVC/PV names from backup metadata (`KubernetesStatus`). Confirm the PVC is **Bound** before starting or syncing the application.

7. For CNPG PGDATA volumes, follow the extra metadata and reconciliation steps in [storage/cloudnative-pg/README.md](../cloudnative-pg/README.md#restore-a-database) before re-enabling the Cluster. Postgres replays WAL from the restored PGDATA volume; the restore is crash-consistent to the backup point.
8. Resume ArgoCD syncs for the applications, verify their data, and confirm each restored PVC has both backup labels so it rejoins the `encrypted-backup` group. Verify the next `daily-backup` run succeeds.
9. Vault can be restored via its Longhorn volume and unsealed with 3 of the 5 original unseal keys. The independent age-encrypted Raft snapshot path is documented in [security/vault/README.md](../../security/vault/README.md#raft-backups).

Volumes outside the backup scope (Harbor, Garage, monitoring, CoreDNS blocklist, model-watch, github-release-monitor, Immich server cache) are intentionally not restored from B2; GitOps recreates them fresh and encrypted.

## Inspecting a PVC

See [DEBUGGING.md](../../DEBUGGING.md#inspect-pvc) for a recipe to spin up a `pvc-inspector` pod attached to a Longhorn volume.
