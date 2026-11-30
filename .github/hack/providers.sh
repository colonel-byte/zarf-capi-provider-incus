#!/usr/bin/env bash

set -e
set -u
set -o pipefail

# Fetches the upstream release that zarf.yaml's metadata.version pins and stages everything the
# three install components ship, so the manifests can never name a tag the package's images do
# not carry:
#
#   - infrastructure-components.yaml, with the clusterctl `${VAR:=default}` variables resolved
#     to their defaults, for the raw-manifests component - nothing on a bare cluster would
#     substitute them
#   - a ConfigMap holding the components and metadata unmodified, named for the version and
#     labeled for the `fetchConfig` selector both provider CRs carry, for the Turtles and
#     sig-operator components - the operator substitutes the variables itself

version="v$(yq '.metadata.version' zarf.yaml)"
dir=".direnv/manifests"
mkdir -p "$dir"

curl -fsSL -o "$dir/components.yaml" \
  "https://github.com/lxc/cluster-api-provider-incus/releases/download/${version}/infrastructure-components.yaml"
curl -fsSL -o "$dir/metadata.yaml" \
  "https://github.com/lxc/cluster-api-provider-incus/releases/download/${version}/metadata.yaml"

# shortcut: only resolves `${VAR:=default}` forms, which is every variable this release carries;
# upgrade to `clusterctl generate yaml` if upstream ever ships a defaultless variable
sed -E 's/\$\{[A-Z_0-9]+:=([^}]*)\}/\1/g' "$dir/components.yaml" > "$dir/infrastructure-components.yaml"

version="$version" yq -n "
  .apiVersion = \"v1\" |
  .kind = \"ConfigMap\" |
  .metadata.name = strenv(version) |
  .metadata.namespace = \"capn-system\" |
  .metadata.labels.\"provider-components\" = \"incus\" |
  .data.components = load_str(\"$dir/components.yaml\") |
  .data.metadata = load_str(\"$dir/metadata.yaml\")
" > "$dir/provider-configmap.yaml"
