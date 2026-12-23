# CoreDNS (LAN DNS)

Provides LAN DNS for `*.drmarchent.com` via namespace `coredns-lan`. The Corefile answers the `drmarchent.com` zone with the LAN gateway IP `192.168.1.12`, applies a DNS blocklist, forwards other queries over DNS-over-TLS to `8.8.8.8` / `8.8.4.4`, and is advertised over Cilium LB IPAM/L2.

## Deployment

Managed by the `coredns-lan` ArgoCD Application (`ci-cd/argo-cd/applications/bootstrap/coredns-lan.yaml`), which syncs `networking/coredns`.

## Contents

- `deployment.yaml`: two-replica CoreDNS Deployment with Corefile and blocklist volumes.
- `corefile-configmap.yaml`: `corefile-coredns-lan` ConfigMap.
- `service.yaml`: LoadBalancer Service with Cilium LAN IP/L2 annotations.
- `blocklist-persistent-volume-claim.yaml`: 100Mi `coredns-blocklist` PVC on `longhorn-encrypted` (not backed up).
- `blocklist-cron-job.yaml`: daily Hagezi Pro blocklist updater.
- `service-monitor.yaml`: Prometheus ServiceMonitor.
