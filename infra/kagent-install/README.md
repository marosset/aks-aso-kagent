# kagent install

The examples in `infra/kustomize/kagent-agents` require the kagent Foundry backend, which merged into kagent via PR [`kagent-dev/kagent#2091`](https://github.com/kagent-dev/kagent/pull/2091) and is available in kagent `main` (and the 0.10.x release).

These examples use images built from kagent `main`. Install from a kagent `main` checkout and set `KAGENT_CHART_ROOT` to that checkout's `helm` directory, or use the published kagent chart.

Published image tag: `kagent-foundry-main-446cfcf7`.

Published GHCR repositories:

- `ghcr.io/marosset/kagent/kagent-dev/kagent/app:kagent-foundry-main-446cfcf7`
- `ghcr.io/marosset/kagent/kagent-dev/kagent/controller:kagent-foundry-main-446cfcf7`
- `ghcr.io/marosset/kagent/kagent-dev/kagent/golang-adk:kagent-foundry-main-446cfcf7`
- `ghcr.io/marosset/kagent/kagent-dev/kagent/golang-adk:kagent-foundry-main-446cfcf7-full`
- `ghcr.io/marosset/kagent/kagent-dev/kagent/kagent-adk:kagent-foundry-main-446cfcf7`
- `ghcr.io/marosset/kagent/kagent-dev/kagent/skills-init:kagent-foundry-main-446cfcf7`
- `ghcr.io/marosset/kagent/kagent-dev/kagent/ui:kagent-foundry-main-446cfcf7`

## Public GHCR path

Use `values.ghcr.example.yaml` as the starting values file. It sets the chart's global `registry` and `tag`, which are inherited by the controller, UI, generated agent runtime image, and skills-init image unless overridden.

Install from the local chart checkout:

```bash
export KAGENT_CHART_ROOT="${KAGENT_CHART_ROOT:-$HOME/src/github.com/kagent-dev/kagent/helm}"
helm repo add oauth2-proxy https://oauth2-proxy.github.io/manifests
helm repo update oauth2-proxy
helm dependency build "$KAGENT_CHART_ROOT/kagent-crds"
helm upgrade --install kagent-crds "$KAGENT_CHART_ROOT/kagent-crds" \
  --namespace kagent \
  --create-namespace
helm dependency build "$KAGENT_CHART_ROOT/kagent"
helm upgrade --install kagent "$KAGENT_CHART_ROOT/kagent" \
  --namespace kagent \
  --create-namespace \
  --values infra/kagent-install/values.ghcr.example.yaml
```

## Private ACR path

`values.private-acr.example.yaml` is retained as a template for private registry testing. Replace the placeholder registry and tag with values you control.

If the chart is later pushed to an OCI registry, the install shape will be similar to:

```bash
helm upgrade --install kagent oci://<private-acr-name>.azurecr.io/helm/<chart-name> \
  --namespace kagent \
  --create-namespace \
  --values values.private-acr.yaml
```

Use registry-native pull rights or `imagePullSecrets` rather than storing registry credentials in this repo.

The example values disable the chart's bundled demo agents because those agents use the default OpenAI `ModelConfig` and require a `kagent-openai` secret. The Foundry example in this repo creates its own `ModelConfig` and `Agent` instead.
