# Gateway API

External and LAN HTTP(S) traffic uses the Kubernetes Gateway API, implemented by Cilium with LB IPAM / L2 announcements.

## ArgoCD ownership

There is no kustomization at `networking/gateway/` itself; two Applications own the subdirectories:

- `gateway-operator` (`ci-cd/argo-cd/applications/bootstrap/gateway-operator.yaml`): applies Gateway API CRDs from `networking/gateway/operator/kustomization.yaml`. Cilium is the gateway implementation; this does not deploy a separate controller.
- `gateway-resources` (`ci-cd/argo-cd/applications/bootstrap/gateway-resources.yaml`): applies `networking/gateway/resources` (ReferenceGrants, Gateways, HTTPRoutes).

## Layout

- `resources/gateways/lan.yaml`: `Gateway` `lan-gateway` (`gatewayClassName: cilium`, LB IP `192.168.1.12`) with per-host HTTPS listeners using `<app>-homelab-local-tls` Secrets, plus an HTTP redirect listener.
- `resources/gateways/cloudflared-tunnel.yaml`: `Gateway` `cloudflare-gateway` (`20.0.0.0`) for Cloudflare Tunnel traffic using `wildcard-drmarchent-local-tls`.
- `resources/http-routes/<app>.yaml`: per-app `HTTPRoute` resources; `http-to-https-redirect.yaml` handles port 80 redirects.
- `resources/reference-grants/`: cross-namespace grants for Gateway → TLS Secrets and HTTPRoute → Authelia ExternalAuth.

Gateways and HTTPRoutes are rendered by OpenTofu from `terraform/01-templates/templates/networking/gateway/`; edit the `.tftpl` templates. ReferenceGrants are maintained directly. Validate with `kubectl kustomize networking/gateway/operator` and `kubectl kustomize networking/gateway/resources`.
