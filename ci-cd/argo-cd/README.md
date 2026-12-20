# Argo CD

ArgoCD is self-managed via GitOps after the initial bootstrap. The `argocd-helm`
Application (`ci-cd/argo-cd/applications/bootstrap/argocd-helm.yaml`) adopts the
Helm release and handles all future upgrades.

## Initial Bootstrap (one-time)

```bash
export ARGOCD_HELM_VER=10.20.12

helm repo add argo https://argoproj.github.io/argo-helm && helm repo update

helm upgrade argocd argo/argo-cd \
    --install \
    --namespace argocd \
    --create-namespace \
    --version ${ARGOCD_HELM_VER} \
    -f ci-cd/argo-cd/values.yaml

kubectl apply -f ci-cd/argo-cd/applications/app-of-apps-bootstrap.yaml
```

After bootstrap, edit `ci-cd/argo-cd/values.yaml` and push to Git; the
`argocd-helm` Application syncs the change automatically.

## App of Apps

`ci-cd/argo-cd/applications/app-of-apps-bootstrap.yaml` is the root Application.
It reconciles every Application manifest under
`ci-cd/argo-cd/applications/bootstrap/`.

### Removal

```bash
kubectl delete -f ci-cd/argo-cd/applications/app-of-apps-bootstrap.yaml
```

## Accessing the Argo CD UI

```bash
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

Then open [https://localhost:8080](https://localhost:8080) in your browser.
Retrieve the initial admin password with:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```
