# Immich

Self-hosted photo and video library ([immich-app/immich](https://github.com/immich-app/immich)), served at `https://photos.drmarchent.com`.

Deployed via ArgoCD (`ci-cd/argo-cd/applications/bootstrap/immich.yaml`) using the Helm chart `oci://ghcr.io/immich-app/immich-charts/immich` (`0.14.0`) with values from `applications/immich/helm/values.yaml` and resources from `applications/immich/resources/`.

Authentication is OIDC via Authelia, restricted to the `admins` group with 2FA. Local password login is disabled.

PostgreSQL is provided by CloudNative-PG (`cnpg-immich`), and media is stored on the `immich-library` Longhorn PVC.

The `immich-library` and `cnpg-immich` PGDATA volumes are in the Longhorn `encrypted-backup` group and backed up daily to B2. The `immich-server-cache` volume is disposable cache and is not backed up.
