# Working in this repository

This repository packages the [Incus infrastructure provider for Cluster API](https://github.com/lxc/cluster-api-provider-incus) as a Zarf package with no chart: `.github/hack/providers.sh` stages everything at create time from the upstream release that `metadata.version` pins, and three mutually exclusive components install it raw, via Rancher Turtles, or via the sig cluster-api-operator. One version moves everything - `metadata.version`, both provider CRs in `manifest/`, and the controller image all pin the same upstream tag, in one renovate PR.

## First, if this repository was just created from the template

This file came from [`colonel-byte/zarf-template`](https://github.com/colonel-byte/zarf-template) and still carries its placeholders. Replace them before doing anything else, and treat it as one change rather than a thing to come back to - a placeholder that survives the first commit is a wrong URL nothing will ever fail on.

```sh
grep -rn 'colonel-byte/zarf-capi-provider-incus\|capi-provider-incus\|TEMPLATE:' . --exclude-dir=.git
```

- **`colonel-byte/zarf-capi-provider-incus`** - the new repository's slug: the `org.opencontainers.image.source` annotation in `zarf.yaml`, and the chart refs if the chart lives in this org.
- **`capi-provider-incus`** - the package's short name: `metadata.name`, the `capi-provider-incus-images` / `capi-provider-incus-chart` component names, `common/zarf.yaml`, `pkg=` in [`.github/hack/zarf.sh`](.github/hack/zarf.sh), and `package: zarf/capi-provider-incus` in [`.github/workflows/clean-images.yml`](.github/workflows/clean-images.yml). The component names and the hack script's `pkg` must agree - the yq splice finds components by `<pkg>-images` / `<pkg>-chart`.
- **`TEMPLATE:`** comments - the decisions that cannot be templated: the chart's OCI url and renovate annotations, the flavors list (hack script and release caller both), the README prose sections, and each workflow's pinned `uses: colonel-byte/.github/...@<sha>` - check that repo's `main` for a newer commit SHA.

**Placeholders are only half of it.** A template copies files, not settings:

- Labels the renovate config adds do not exist yet: `gh label create renovate/oci; gh label create renovate/action`.
- Secrets: `COSIGN_KEY`, `COSIGN_PASS`, `DOCKER_HUB_USER`, `DOCKER_HUB_TOKEN` - these should be org-level Actions secrets already; the callers use `secrets: inherit`.
- Renovate is self-hosted via [`renovate.yaml`](.github/workflows/renovate.yaml) and needs the `RELEASE_PLEASE_GITHUB_APP_ID` / `RELEASE_PLEASE_GITHUB_APP_SECRET` secrets (org-level, same app as the other repos); `renvote.yml` fires on its PRs, gated on the `renovate/` branch prefix.
- First run: push to `main` -> `release.yml` publishes `ghcr.io/colonel-byte/zarf/capi-provider-incus` -> verify with `zarf package pull oci://... --key <cosign.pub>` -> wait for the first renovate PR and confirm renvote pushes the find-images commit.

Delete this whole section once it is done.

## How the package fits together

- [`zarf.yaml`](zarf.yaml) holds metadata, the `capi-provider-incus-images` component, and three install components: `capi-provider-incus-manifests` (raw, clusterctl variables resolved to defaults), `rancher-turtle-artifacts` (`CAPIProvider` + ConfigMap), and `sig-operator-artifacts` (`InfrastructureProvider` + the same ConfigMap). The ConfigMap and substituted manifests are generated into `.direnv/manifests/` by [`.github/hack/providers.sh`](.github/hack/providers.sh), which `zarf.yaml`'s onCreate action and the find-images regen both run.
- **Do not hand-edit the images list.** [`.github/hack/zarf.sh`](.github/hack/zarf.sh) regenerates it from `zarf dev find-images` on every renovate PR; hand-written per-image fields (`id`, `source`) survive because the splice matches on the repository. New images belong in the upstream manifests (where `find-images` reads them from the staged raw component) or in `x-artifacts.images`, not in the list directly.
- Every pinned version carries a `# renovate: datasource=... depName=...` comment on the line above it - that comment is what lets renovate move the pin. A pin without one never updates.
- Build and lint locally with `zarf package create --confirm . --flavor upstream` and `zarf dev lint .`.

# Markdown line formatting

## Do not hard-wrap lines in Markdown documents

Markdown files should NOT have hard-wrapped or truncated lines. Instead, write full paragraphs and list items on single, continuous lines without manual line breaks, letting editors and renderers handle line wrapping dynamically.

- Write entire paragraphs or list items on a single line without manual line breaks / hard wraps.
- Let editors and rendering tools handle line wrapping dynamically.

## Pad table cells so the columns line up

Tables are written in their aligned form, so that the source reads as a table and a reviewer can see the columns without rendering the file. Pad every cell with spaces to the width of the widest cell in its column, keep one space of padding inside each pipe, and run the dashes of the delimiter row out to that same width. Every line of the table then has the same length.

Write this:

```markdown
| Path                                   | What it holds     |
| -------------------------------------- | ----------------- |
| `.spec.config.registries[N].auth.user` | Registry username |
```

Not this:

```markdown
| Path | What it holds |
| --- | --- |
| `.spec.config.registries[N].auth.user` | Registry username |
```

Adding a row that is wider than the column repads the whole table, which is expected - the alignment is part of the content, not a one-time cleanup.

## Writing style

Use `-` (hyphen), not `—` (em dash), wherever a hyphen reads fine.

# Git

## Commit messages

Keep commit messages to a short title only - no body paragraph explaining the change. End with a `Co-Authored-By` trailer.

```
chore(resources): updated resources files

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
```
