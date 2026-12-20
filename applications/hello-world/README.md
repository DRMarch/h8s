# Hello World
This application provides a simple hello world for debugging that the networking into the cluster is working correctly.

## Deployment

Deployed via ArgoCD (`ci-cd/argo-cd/applications/bootstrap/hello-world.yaml`),
or manually from the repo root:

```bash
kubectl apply -k applications/hello-world
```
