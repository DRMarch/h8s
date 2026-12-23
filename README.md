# h8s

A repository for my home Kubernetes lab setup.

## Overview

This repo documents the configuration and management of my personal Kubernetes homelab, designed for high availability and efficient resource use. The cluster consists of three nodes, each serving as a control plane node with stacked etcd, and also functioning as worker nodes due to hardware constraints. All nodes are TRIGKEY N100 mini-PCs, each equipped with 16GB RAM and 512GB storage.

**Key Features:**

- **High Availability:** All three nodes act as control plane nodes with stacked etcd for resilience.
- **Resource Efficiency:** Control plane nodes are also schedulable for workloads.
- **Hardware:**
  - 3× TRIGKEY N100
  - 16GB RAM per node
  - 512GB storage per node


## Prerequisites

- [Devbox](https://github.com/jetify-com/devbox) for `kubectl`, `opentofu`, `helm`, `age`, `rclone`, and `go-task`.
- OpenTofu workspaces and manifest templates: see [terraform/README.md](./terraform/README.md).

## Documentation

- [SETUP.md](./SETUP.md) — Cluster bootstrap (kubeadm, kube-vip, Cilium, Vault, ...).
- [AGENTS.md](./AGENTS.md) — Conventions, security rules, and operating permissions.
- [DEBUGGING.md](./DEBUGGING.md) — Common debugging recipes.
- [terraform/README.md](./terraform/README.md) — OpenTofu workspaces and secrets handling.
- Component docs live in each component directory (`applications/`, `networking/`, `storage/`, `security/`, `monitoring/`).
- Operational notes and research live under `docs/` (currently gitignored); Longhorn restore is documented in [storage/longhorn/README.md](./storage/longhorn/README.md#restore-a-backup).
