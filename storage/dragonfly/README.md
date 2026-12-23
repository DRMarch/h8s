# DragonflyDB

The [Dragonfly Operator](https://github.com/dragonflydb/dragonfly-operator)
manages Redis-compatible in-memory datastores in the cluster.

## Architecture

| Component | Detail |
|---|---|
| Operator namespace | `dragonfly-operator-system` |
| Operator sync-wave | `-397` (ArgoCD) |
| Chart | `ghcr.io/dragonflydb/dragonfly-operator/helm` chart `dragonfly-operator` v1.9.0 |
| Dragonfly instance | `searxng-dragonfly` in the `searxng` namespace (SearXNG cache) |
| CRDs | `dragonflies.dragonflydb.io` (installed by the operator) |

## Deployment

- Operator: ArgoCD Application `dragonfly-operator-helm` with values in
  `storage/dragonfly/operator/values.yaml`.
- Instances: ArgoCD Application `dragonfly-resources` renders
  `storage/dragonfly/resources/` (the `Dragonfly` CR, `PodMonitor`, and
  `network-policy.yaml`).

Verify:

```bash
kubectl get pods -n dragonfly-operator-system
kubectl get dragonfly -n searxng
```

## Adding an instance

Create a directory under `storage/dragonfly/resources/` with a `Dragonfly` CR
and a `kustomization.yaml` (use `resources/searxng/` as the template), then add
it to `storage/dragonfly/resources/kustomization.yaml`.
