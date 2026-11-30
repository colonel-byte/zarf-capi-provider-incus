# `capi-provider-incus`

This package deploys the [Incus infrastructure provider for Cluster API](https://github.com/lxc/cluster-api-provider-incus), tracking its upstream releases one-to-one - the package version is the provider version. It offers the same release three ways, as mutually exclusive components: the raw manifests for clusters without an operator, a `CAPIProvider` for Rancher Turtles clusters, and an `InfrastructureProvider` for clusters running the sig cluster-api-operator (the zarf-operator-capi package).

## Build

```sh
zarf package create --confirm . --flavor upstream
```

Published automatically on every push to `main` as `oci://ghcr.io/colonel-byte/zarf/capi-provider-incus`, signed with the org cosign key. A `v*` tag publishes an additional stable tag.

## Deploy

```sh
zarf package deploy oci://ghcr.io/colonel-byte/zarf/capi-provider-incus \
  --key https://raw.githubusercontent.com/colonel-byte/.github/refs/heads/main/cosign.pub \
  --confirm
```

Every component is optional, so `--confirm` alone installs nothing - name the images component plus exactly one install path:

```sh
--components capi-provider-incus-images,capi-provider-incus-manifests   # raw, no operator
--components capi-provider-incus-images,rancher-turtle-artifacts        # Rancher Turtles
--components capi-provider-incus-images,sig-operator-artifacts          # sig cluster-api-operator
```

## What it needs off the cluster

Nothing at deploy time, but the workload clusters this provider then creates need the Incus/LXD endpoint it is configured against reachable from the management cluster. Building the package needs GitHub reachable: `.github/hack/providers.sh` downloads the pinned release's `infrastructure-components.yaml` and `metadata.yaml`.

## Check before you deploy

Core Cluster API must be on the cluster first whichever path you deploy, and the operator paths additionally need their CRDs present:

```sh
kubectl get crds clusters.cluster.x-k8s.io
kubectl get crds infrastructureproviders.operator.cluster.x-k8s.io   # before sig-operator-artifacts
kubectl get crds capiproviders.turtles-capi.cattle.io                # before rancher-turtle-artifacts
```

## Gotchas

- Deploy only one install path. The two operator components install the same ConfigMap, and the raw manifests install what the operator would render - two paths on one cluster fight over the same objects.
- The raw-manifests component resolves the upstream `${VAR:=default}` clusterctl variables to their defaults at create time; the operator components ship them unresolved, because the operator substitutes them itself (override via the CR's `configSecret`).
- The ConfigMap's name is the provider version, which is how the operator matches it to the CR's `spec.version` - the pins in `zarf.yaml` and both `manifest/` CRs move together in one renovate PR.

## Layout

| Path                         | What lives there                                                               |
| ---------------------------- | ------------------------------------------------------------------------------ |
| `zarf.yaml`                  | The package: metadata, images component, three install components              |
| `manifest/turtle/`           | The `CAPIProvider` CR for Rancher Turtles                                      |
| `manifest/operator/`         | The `InfrastructureProvider` CR for the sig cluster-api-operator               |
| `.github/hack/providers.sh`  | Stages the pinned release's manifests and ConfigMap into `.direnv/` at create  |
| `.github/hack/zarf.sh`       | Regenerates the images list from `zarf dev find-images` on renovate PRs        |
