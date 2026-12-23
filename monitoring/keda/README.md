# KEDA

[KEDA](https://keda.sh/) is the cluster's event-driven autoscaling operator. Workloads opt in with `ScaledObject` resources.

## Deployment

- ArgoCD Application `keda` (`ci-cd/argo-cd/applications/bootstrap/keda.yaml`)
- Chart `keda` from `https://kedacore.github.io/charts`, version `2.21.2`
- Values: `monitoring/keda/values.yaml`
- Namespace `keda`, sync-wave `1`

## Current consumer

`applications/immich/resources/immich-ml-scaledobject.yaml` scales `immich-machine-learning` in namespace `immich` between 1 and 4 replicas using a Prometheus trigger on Immich queue metrics (poll every 15s, 300s cooldown).

## Inspecting

```bash
kubectl -n argocd get application keda
kubectl -n keda get pods
kubectl get scaledobjects -A
kubectl -n immich describe scaledobject immich-machine-learning
kubectl -n immich get hpa
```
